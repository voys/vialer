// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;

/// Finds the comment again on later pipelines, to update it instead of adding
/// another.
const _marker = '<!-- screenshot-collages -->';

/// Any other brand comes after these.
const _brandOrder = ['voys', 'vialer', 'verbonden', 'annabel'];

/// Posts the collages Codemagic rendered on the merge request, given the
/// `annotations.json` that `ci_utils:build_via_codemagic` wrote their links to.
Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final api =
      'https://gitlab.wearespindle.com/api/v4/projects/${env['CI_PROJECT_ID']}';
  final headers = {'Private-Token': ?env['GITLAB_API_TOKEN']};
  if (headers.isEmpty) _fail('GITLAB_API_TOKEN not found.');
  final notes = Uri.parse(
    '$api/merge_requests/${env['CI_MERGE_REQUEST_IID']}/notes',
  );

  final annotations =
      jsonDecode(File(args.single).readAsStringSync()) as Map<String, dynamic>;
  final artefacts = [
    for (final entry in annotations['artefacts'] as List? ?? const [])
      (entry as Map<String, dynamic>)['external_link'] as Map<String, dynamic>,
  ];

  // Codemagic can hand them over zipped together.
  final collages = <String, List<int>>{};
  for (final artefact in artefacts) {
    final name = artefact['label'] as String;
    final bytes = _ok(
      await http.get(Uri.parse(artefact['url'] as String)),
    ).bodyBytes;

    if (name.endsWith('.zip')) {
      for (final file in ZipDecoder().decodeBytes(bytes).files) {
        final fileName = file.name.split('/').last;
        if (file.isFile && _isCollage(fileName)) {
          collages[fileName] = file.content;
        }
      }
    } else if (_isCollage(name)) {
      collages[name] = bytes;
    }
  }
  if (collages.isEmpty) _fail('Codemagic made no collages.');

  // Codemagic's links expire after a week, an upload stays with the project.
  final images = <String, String>{};
  for (final MapEntry(key: name, value: bytes) in collages.entries) {
    final upload = http.MultipartRequest('POST', Uri.parse('$api/uploads'))
      ..headers.addAll(headers)
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: name));
    final response = _ok(await http.Response.fromStream(await upload.send()));
    images[name] =
        (jsonDecode(response.body) as Map<String, dynamic>)['url'] as String;
  }

  // Named collage_<brand>_<platform>[_dark].png.
  final rendered = {for (final name in images.keys) name.split('_')[1]};
  final brands = [
    ..._brandOrder.where(rendered.contains),
    ...rendered.where((brand) => !_brandOrder.contains(brand)),
  ];
  final body = [
    _marker,
    '### Screenshots',
    'Rendered from ${env['CI_COMMIT_SHORT_SHA']}.',
    for (final brand in brands) _section(brand, images),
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

  if (existing == null) {
    _ok(await http.post(notes, headers: headers, body: {'body': body}));
    print('Posted the collages on the merge request.');
  } else {
    _ok(
      await http.put(
        Uri.parse('$notes/${existing['id']}'),
        headers: headers,
        body: {'body': body},
      ),
    );
    print('Updated the collages on the merge request.');
  }
}

bool _isCollage(String fileName) =>
    RegExp(r'^collage_[a-z]+_(ios|android)(_dark)?\.png$').hasMatch(fileName);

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
