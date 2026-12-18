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

/// Finds the reply on the collages that lists the screens that changed.
const _differencesMarker = '<!-- screenshot-differences -->';

const _matchHeading = '### ✅ The screens match main';

/// Main's screens and this branch's own, rendered by
/// `render_main_screenshots.sh`.
const _comparisonZip = 'comparison.zip';

/// Any other brand comes after these.
const _brandOrder = ['voys', 'vialer', 'verbonden', 'annabel'];

/// Posts the collages Codemagic rendered on the merge request, given the
/// `annotations.json` that `ci_utils:build_via_codemagic` wrote their links to,
/// and replies to them with the screens that look different from main.
Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final api =
      'https://gitlab.wearespindle.com/api/v4/projects/${env['CI_PROJECT_ID']}';
  final headers = {'Private-Token': ?env['GITLAB_API_TOKEN']};
  if (headers.isEmpty) _fail('GITLAB_API_TOKEN not found.');
  final mergeRequest = '$api/merge_requests/${env['CI_MERGE_REQUEST_IID']}';
  final notes = Uri.parse('$mergeRequest/notes');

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

  // Named collage_<brand>_<platform>[_dark].png.
  final rendered = {for (final name in images.keys) name.split('_')[1]};
  final body = [
    _marker,
    '### Screenshots',
    'Rendered from ${env['CI_COMMIT_SHORT_SHA']}.',
    for (final brand in _ordered(rendered)) _section(brand, images),
  ].join('\n\n');

  final existing =
      (jsonDecode(
                _ok(
                  await http.get(
                    notes.replace(
                      queryParameters: {'sort': 'asc', 'per_page': '100'},
                    ),
                    headers: headers,
                  ),
                ).body,
              )
              as List)
          .cast<Map<String, dynamic>>()
          .where((note) => (note['body'] as String).startsWith(_marker))
          .firstOrNull;

  final int noteId;
  if (existing == null) {
    final response = _ok(
      await http.post(notes, headers: headers, body: {'body': body}),
    );
    noteId = (jsonDecode(response.body) as Map<String, dynamic>)['id'] as int;
    print('Posted the collages on the merge request.');
  } else {
    noteId = existing['id'] as int;
    _ok(
      await http.put(
        Uri.parse('$notes/$noteId'),
        headers: headers,
        body: {'body': body},
      ),
    );
    print('Updated the collages on the merge request.');
  }

  if (comparison == null) {
    print('Codemagic rendered nothing to compare with main.');
    return;
  }

  await _replyWithDifferences(
    api: api,
    mergeRequest: mergeRequest,
    headers: headers,
    collagesNoteId: noteId,
    commit: env['CI_COMMIT_SHORT_SHA'],
    comparison: comparison,
  );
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

/// The brand's collages, folded away so the comment stays short. Each dark
/// collage follows its light one, to compare them.
String _section(String brand, Map<String, String> images) {
  final collages = [
    for (final (platform, label) in const [
      ('ios', 'iOS'),
      ('android', 'Android'),
    ])
      for (final (suffix, appearance) in const [('', ''), ('_dark', ' dark')])
        if (images['collage_${brand}_$platform$suffix.png'] case final url?)
          '![$brand $label$appearance]($url)',
  ];

  return '<details><summary>$brand</summary>\n\n'
      '${collages.join('\n\n')}\n\n'
      '</details>';
}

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

/// Replies to the collages with the screens in [comparison] that differ from
/// main, and keeps that reply up to date on later pipelines. When they match,
/// it says so and resolves the thread.
Future<void> _replyWithDifferences({
  required String api,
  required String mergeRequest,
  required Map<String, String> headers,
  required int collagesNoteId,
  required String? commit,
  required List<int> comparison,
}) async {
  final screens = <String, _Screen>{};
  var mainCommit = 'unknown';
  for (final file in ZipDecoder().decodeBytes(comparison).files) {
    if (!file.isFile) continue;
    final path = file.name.replaceFirst(RegExp(r'^\./'), '');
    if (path == 'main_commit') {
      mainCommit = utf8.decode(file.content).trim();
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
  final brands = _ordered({for (final screen in changed) screen.brand});
  print('${changed.length} of ${screens.length} screens differ from main.');

  final discussion = await _discussionOf(
    Uri.parse('$mergeRequest/discussions'),
    headers,
    collagesNoteId,
  );
  final discussionUrl = '$mergeRequest/discussions/${discussion['id']}';
  final reply = (discussion['notes'] as List)
      .cast<Map<String, dynamic>>()
      .where((note) => (note['body'] as String).startsWith(_differencesMarker))
      .firstOrNull;

  final matched = changed.isEmpty;
  final matchedBefore =
      reply != null && (reply['body'] as String).contains(_matchHeading);

  final String body;
  if (matched) {
    // "Again" once they differed, and kept on later pipelines that match too.
    final again =
        reply != null &&
        (!matchedBefore ||
            (reply['body'] as String).contains('$_matchHeading again'));
    final intro =
        'As of $commit, every screen looks the same as on main '
        '($mainCommit).';
    body = [
      _differencesMarker,
      again ? '$_matchHeading again' : _matchHeading,
      intro,
    ].join('\n\n');
  } else {
    final intro =
        'Compared with main ($mainCommit), these screens look '
        'different. Pink marks the changed area.';
    body = [
      _differencesMarker,
      '### Changed screens (${changed.length})',
      intro,
      for (final brand in brands)
        await _differencesSection(
          api,
          headers,
          brand,
          changed.where((screen) => screen.brand == brand).toList()
            ..sort((a, b) => a.fileName.compareTo(b.fileName)),
        ),
    ].join('\n\n');
  }

  if (reply == null) {
    _ok(
      await http.post(
        Uri.parse('$discussionUrl/notes'),
        headers: headers,
        body: {'body': body},
      ),
    );
  } else {
    _ok(
      await http.put(
        Uri.parse('$discussionUrl/notes/${reply['id']}'),
        headers: headers,
        body: {'body': body},
      ),
    );
  }

  // Reopened only when it was resolved for matching, so a thread someone
  // resolved after reading the differences stays resolved.
  if (matched || matchedBefore) {
    _ok(
      await http.put(
        Uri.parse(discussionUrl),
        headers: headers,
        body: {'resolved': '$matched'},
      ),
    );
  }

  print(
    matched
        ? 'Replied that the screens match main.'
        : 'Replied with the screens that differ from main.',
  );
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

/// The thread [noteId] is in, which a reply turns it into if it was a lone
/// comment.
Future<Map<String, dynamic>> _discussionOf(
  Uri discussions,
  Map<String, String> headers,
  int noteId,
) async {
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
      if ((discussion['notes'] as List).any((note) => note['id'] == noteId)) {
        return discussion;
      }
    }
    page = response.headers['x-next-page'] ?? '';
  }
  _fail('Found no thread with the collages comment ($noteId).');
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
