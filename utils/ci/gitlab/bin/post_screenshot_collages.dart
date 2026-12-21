// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

/// Finds the comment again on later pipelines, to update it instead of adding
/// another.
const _marker = '<!-- screenshot-collages -->';

/// Tells a later pipeline it resolved the thread itself, to reopen it when
/// screens differ.
const _resolvedMarker = '<!-- resolved-by-pipeline -->';

/// Main's screens and this branch's own, rendered by
/// `render_main_screenshots.sh`.
const _comparisonZip = 'comparison.zip';

/// Any other brand comes after these.
const _brandOrder = ['voys', 'vialer', 'verbonden', 'annabel'];

/// Posts a thread on the merge request saying whether its screens look
/// different from main, with the collages Codemagic rendered below it, given
/// the `annotations.json` that `ci_utils:build_via_codemagic` wrote their
/// links to.
///
/// With differences the thread stays open for someone to resolve, without it
/// is resolved straight away. Later pipelines update the same thread.
Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final commit = env['CI_COMMIT_SHORT_SHA'];
  final api =
      'https://gitlab.wearespindle.com/api/v4/projects/${env['CI_PROJECT_ID']}';
  final headers = {'Private-Token': ?env['GITLAB_API_TOKEN']};
  if (headers.isEmpty) _fail('GITLAB_API_TOKEN not found.');
  final mergeRequest = '$api/merge_requests/${env['CI_MERGE_REQUEST_IID']}';

  final annotations =
      jsonDecode(File(args.single).readAsStringSync()) as Map<String, dynamic>;
  final artefacts = [
    for (final entry in annotations['artefacts'] as List? ?? const [])
      (entry as Map<String, dynamic>)['external_link'] as Map<String, dynamic>,
  ];

  // Codemagic can hand them over zipped together.
  final collages = <String, List<int>>{};
  List<int>? comparison;
  for (final artefact in artefacts) {
    final name = artefact['label'] as String;
    final bytes = _ok(
      await http.get(Uri.parse(artefact['url'] as String)),
    ).bodyBytes;

    if (name == _comparisonZip) {
      comparison = bytes;
    } else if (name.endsWith('.zip')) {
      for (final file in ZipDecoder().decodeBytes(bytes).files) {
        final fileName = file.name.split('/').last;
        if (!file.isFile) continue;
        if (fileName == _comparisonZip) {
          comparison = file.content;
        } else if (_isCollage(fileName)) {
          collages[fileName] = file.content;
        }
      }
    } else if (_isCollage(name)) {
      collages[name] = bytes;
    }
  }
  if (collages.isEmpty) _fail('Codemagic made no collages.');

  final images = {
    for (final MapEntry(key: name, value: bytes) in collages.entries)
      name: await _upload(api, headers, name, bytes),
  };

  final existing = await _findComment(mergeRequest, headers);
  final resolvedBefore =
      (existing?.note['body'] as String?)?.contains(_resolvedMarker) ?? false;

  final List<String> summary;
  final bool? matched;
  if (comparison == null) {
    print('Codemagic rendered nothing to compare with main.');
    matched = null;
    summary = [
      // Only when the pipeline resolves it: a new thread, or one it resolved
      // before.
      if (existing == null || resolvedBefore) _resolvedMarker,
      '### Screenshots',
      "They couldn't be compared with main this time.",
    ];
  } else {
    final (:mainCommit, :behind, :changed) = _compare(comparison);
    matched = changed.isEmpty;
    final compared =
        'Compared with main where this branch started ($mainCommit)';
    final commits = behind == 1 ? 'commit' : 'commits';
    final warning =
        '> **This branch is $behind $commits behind main**, so the screens '
        "may look different once it's merged. Rebase it on main for an "
        'accurate comparison.';
    if (matched) {
      summary = [
        _resolvedMarker,
        '### ✅ No changed screens',
        if (behind > 0) warning,
        '$compared, every screen looks the same.',
      ];
    } else {
      final intro =
          '$compared, these screens look different. '
          "Pink marks the changed area. Resolve this thread once you've had "
          'a look.';
      summary = [
        '### Changed screens (${changed.length})',
        if (behind > 0) warning,
        intro,
        for (final brand in _ordered({
          for (final screen in changed) screen.brand,
        }))
          await _differencesSection(
            api,
            headers,
            brand,
            changed.where((screen) => screen.brand == brand).toList()
              ..sort((a, b) => a.fileName.compareTo(b.fileName)),
          ),
      ];
    }
  }

  // Named collage_<brand>_<platform>[_dark].png.
  final rendered = {for (final name in images.keys) name.split('_')[1]};
  final body = [
    _marker,
    ...summary,
    '<details><summary>All screenshots</summary>',
    'Rendered from $commit.',
    for (final brand in _ordered(rendered)) _collages(brand, images),
    '</details>',
  ].join('\n\n');

  final String discussionUrl;
  if (existing == null) {
    final response = _ok(
      await http.post(
        Uri.parse('$mergeRequest/discussions'),
        headers: headers,
        body: {'body': body},
      ),
    );
    final id = (jsonDecode(response.body) as Map<String, dynamic>)['id'];
    discussionUrl = '$mergeRequest/discussions/$id';
    print('Posted the screenshots on the merge request.');

    // Only differences are for someone to resolve.
    if (matched != false) await _resolve(discussionUrl, headers, true);
  } else {
    final (:discussionId, :note) = existing;
    discussionUrl = '$mergeRequest/discussions/$discussionId';
    _ok(
      await http.put(
        Uri.parse('$discussionUrl/notes/${note['id']}'),
        headers: headers,
        body: {'body': body},
      ),
    );
    print('Updated the screenshots on the merge request.');

    // Reopened only when it resolved it itself, so a thread someone resolved
    // after looking at the differences stays resolved.
    if (matched == true || (matched == false && resolvedBefore)) {
      await _resolve(discussionUrl, headers, matched!);
    }
  }
}

bool _isCollage(String fileName) =>
    RegExp(r'^collage_[a-z]+_(ios|android)(_dark)?\.png$').hasMatch(fileName);

List<String> _ordered(Iterable<String> brands) => [
  ..._brandOrder.where(brands.contains),
  ...brands.where((brand) => !_brandOrder.contains(brand)),
];

/// Codemagic's links expire after a week, an upload stays with the project.
Future<String> _upload(
  String api,
  Map<String, String> headers,
  String name,
  List<int> bytes,
) async {
  final upload = http.MultipartRequest('POST', Uri.parse('$api/uploads'))
    ..headers.addAll(headers)
    ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: name));
  final response = _ok(await http.Response.fromStream(await upload.send()));
  return (jsonDecode(response.body) as Map<String, dynamic>)['url'] as String;
}

/// The brand's collages. Each dark collage follows its light one, to compare
/// them.
String _collages(String brand, Map<String, String> images) => [
  '#### $brand',
  for (final (platform, label) in const [
    ('ios', 'iOS'),
    ('android', 'Android'),
  ])
    for (final (suffix, appearance) in const [('', ''), ('_dark', ' dark')])
      if (images['collage_${brand}_$platform$suffix.png'] case final url?)
        '![$brand $label$appearance]($url)',
].join('\n\n');

/// One screen of a brand, as it is on main and on this branch. Either is null
/// when the screen only exists on the other.
class _Screen {
  _Screen(this.brand, this.name, this.fileName);

  final String brand;
  final String name;

  /// Starts with its place among the screens, to keep them in order.
  String fileName;

  List<int>? main;
  List<int>? branch;

  /// Only set when both exist and are as large.
  Uint8List? overlay;
}

/// The screens in [comparison] that look different from main, the commit on
/// main they were compared with, and how many commits main has had since.
({String mainCommit, int behind, List<_Screen> changed}) _compare(
  List<int> comparison,
) {
  final screens = <String, _Screen>{};
  var mainCommit = 'unknown';
  var behind = 0;
  for (final file in ZipDecoder().decodeBytes(comparison).files) {
    if (!file.isFile) continue;
    final path = file.name.replaceFirst(RegExp(r'^\./'), '');
    if (path == 'main_commit') {
      mainCommit = utf8.decode(file.content).trim();
      continue;
    }
    if (path == 'main_behind') {
      behind = int.tryParse(utf8.decode(file.content).trim()) ?? 0;
      continue;
    }

    // <brand>/<main|branch>/<place>_<name>.png
    final match = RegExp(
      r'^([A-Za-z]+)/(main|branch)/(\d+_(.+)\.png)$',
    ).firstMatch(path);
    if (match == null) continue;
    final [brand!, side!, fileName!, name!] = match.groups([1, 2, 3, 4]);

    // Matched on name, so a screen added before it doesn't shift its place.
    final screen = screens.putIfAbsent(
      '$brand/$name',
      () => _Screen(brand, name, fileName),
    );
    if (side == 'main') {
      screen.main = file.content;
    } else {
      screen.branch = file.content;
      screen.fileName = fileName;
    }
  }

  final changed = [
    for (final screen in screens.values)
      if (_differs(screen)) screen,
  ];
  print('${changed.length} of ${screens.length} screens differ from main.');
  return (mainCommit: mainCommit, behind: behind, changed: changed);
}

/// Whether [screen] differs from main, keeping an overlay of what changed when
/// it can line the two up.
bool _differs(_Screen screen) {
  final (main, branch) = (screen.main, screen.branch);
  if (main == null || branch == null) return true;
  if (_sameBytes(main, branch)) return false;

  final before = img.decodePng(Uint8List.fromList(main))!;
  final after = img.decodePng(Uint8List.fromList(branch))!;
  if (before.width != after.width || before.height != after.height) {
    return true;
  }

  final width = after.width;
  final changed = Uint8List(width * after.height);
  var any = false;
  final pixel = before.getPixel(0, 0);
  for (final other in after) {
    before.getPixel(other.x, other.y, pixel);
    if (other.r != pixel.r ||
        other.g != pixel.g ||
        other.b != pixel.b ||
        other.a != pixel.a) {
      changed[other.y * width + other.x] = 1;
      any = true;
    }
  }
  // Encoded differently, but drawn the same.
  if (!any) return false;

  final marked = _grow(changed, width, after.height, radius: 10);
  final overlay = img.Image.from(after);
  for (final pixel in overlay) {
    if (marked[pixel.y * width + pixel.x] == 1) {
      // Tinted rather than covered, to still show what it changed into.
      pixel.setRgba(
        (pixel.r + 255) / 2,
        pixel.g / 2,
        (pixel.b + 170) / 2,
        255,
      );
    } else {
      // Faded, so the changes stand out.
      final grey = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
      final faded = 255 - (255 - grey) * 0.25;
      pixel.setRgb(faded, faded, faded);
    }
  }
  screen.overlay = img.encodePng(overlay);
  return true;
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// [mask] with every set pixel grown into a square of [radius] around it, as
/// a single changed pixel is too small to see once the image is scaled down.
Uint8List _grow(
  Uint8List mask,
  int width,
  int height, {
  required int radius,
}) {
  // Rows first, then columns, each counting the set pixels in a sliding
  // window, so it takes as long however much changed.
  Uint8List pass(
    Uint8List from,
    int lines,
    int length,
    int Function(int, int) at,
  ) {
    final to = Uint8List(from.length);
    for (var line = 0; line < lines; line++) {
      var count = 0;
      for (var i = 0; i < radius && i < length; i++) {
        count += from[at(line, i)];
      }
      for (var i = 0; i < length; i++) {
        if (i + radius < length) count += from[at(line, i + radius)];
        if (i - radius - 1 >= 0) count -= from[at(line, i - radius - 1)];
        if (count > 0) to[at(line, i)] = 1;
      }
    }
    return to;
  }

  final rows = pass(mask, height, width, (y, x) => y * width + x);
  return pass(rows, width, height, (x, y) => y * width + x);
}

/// The brand's changed screens in a table: main, this branch and what changed.
Future<String> _differencesSection(
  String api,
  Map<String, String> headers,
  String brand,
  List<_Screen> screens,
) async {
  Future<String> image(
    _Screen screen,
    String side,
    List<int>? bytes, {
    required String otherwise,
  }) async {
    if (bytes == null) return otherwise;
    final url = await _upload(
      api,
      headers,
      '${brand}_${screen.name}_$side.png',
      bytes,
    );
    return '![${screen.name} $side]($url){width=240}';
  }

  final rows = [
    for (final screen in screens)
      [
        screen.name.replaceAll('_', ' '),
        await image(screen, 'main', screen.main, otherwise: '*Not on main*'),
        await image(screen, 'branch', screen.branch, otherwise: '*Removed*'),
        await image(
          screen,
          'changes',
          screen.overlay,
          otherwise: screen.main != null && screen.branch != null
              ? '*The size changed*'
              : '',
        ),
      ].join(' | '),
  ];
  final count = screens.length == 1 ? '1 screen' : '${screens.length} screens';

  return '<details open><summary>$brand · $count</summary>\n\n'
      '| Screen | main | This merge request | Changes |\n'
      '|---|---|---|---|\n'
      '${rows.map((row) => '| $row |').join('\n')}\n\n'
      '</details>';
}

/// The thread with the screenshots, if an earlier pipeline posted it.
///
/// A lone comment from before they were posted as a thread is deleted, as
/// GitLab can't make it one that has to be resolved.
Future<({String discussionId, Map<String, dynamic> note})?> _findComment(
  String mergeRequest,
  Map<String, String> headers,
) async {
  final discussions = Uri.parse('$mergeRequest/discussions');
  for (var page = '1'; page.isNotEmpty;) {
    final response = _ok(
      await http.get(
        discussions.replace(
          queryParameters: {'per_page': '100', 'page': page},
        ),
        headers: headers,
      ),
    );
    for (final discussion
        in (jsonDecode(response.body) as List).cast<Map<String, dynamic>>()) {
      final note = (discussion['notes'] as List)
          .cast<Map<String, dynamic>>()
          .first;
      if (!(note['body'] as String).startsWith(_marker)) continue;

      if (discussion['individual_note'] == true) {
        _ok(
          await http.delete(
            Uri.parse('$mergeRequest/notes/${note['id']}'),
            headers: headers,
          ),
        );
        return null;
      }
      return (discussionId: discussion['id'] as String, note: note);
    }
    page = response.headers['x-next-page'] ?? '';
  }
  return null;
}

Future<void> _resolve(
  String discussionUrl,
  Map<String, String> headers,
  bool resolved,
) async {
  _ok(
    await http.put(
      Uri.parse(discussionUrl),
      headers: headers,
      body: {'resolved': '$resolved'},
    ),
  );
}

http.Response _ok(http.Response response) {
  if (response.statusCode >= 300) {
    _fail(
      '${response.request?.method} ${response.request?.url} returned '
      '${response.statusCode}: ${response.body}',
    );
  }
  return response;
}

Never _fail(String message) {
  print(message);
  exit(1);
}
