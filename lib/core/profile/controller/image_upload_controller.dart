import 'dart:convert';
import 'dart:io';
import 'package:flutter_network_library/flutter_network_library.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:merowish/utils/network_config.dart';
import 'package:mime/mime.dart';

class ImageUploadController extends GetxController {
  var imageFile = Rxn<File>();
  var imageUrl = Rxn<String>();
  final RxString _filename = ''.obs;

  String get filename => _filename.value;

  Future<String?> uploadImage({File? customFile}) async {
    final url = Uri.parse('https://${config.host}/api/v1/open-upload');

    final selectedFile = customFile ?? imageFile.value;
    if (selectedFile == null) {
      return null;
    }

    final mimeType = lookupMimeType(selectedFile.path);
    final contentType = mimeType != null
        ? MediaType.parse(mimeType)
        : MediaType('application', 'octet-stream');

    var request = http.MultipartRequest('POST', url);
    final token = NetworkRequestMaker.authenticator?.getAccessToken();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        selectedFile.path,
        contentType: contentType,
      ),
    );

    try {
      var response = await request.send();
      if (response.statusCode == 201) {
        var responseData = await response.stream.bytesToString();
        Map<String, dynamic> jsonResponse = json.decode(responseData);
        _filename(jsonResponse['data']['fileName']);
        return filename;
      } else {
        throw Exception('Failed to upload file: ${response.statusCode}');
      }
    } catch (e) {
      print('Error uploading file: $e');
      return null;
    }
  }
}
