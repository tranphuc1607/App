import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'api_client.dart';

/// Upload ảnh lên server. Chỉ tài khoản ADMIN gọi được (backend chặn 403).
class UploadService {
  final _dio = ApiClient().dio;

  /// POST /uploads/images (multipart, field "file")
  /// Trả về đường dẫn tương đối dạng "/uploads/abc.jpg" để lưu vào imageUrl.
  ///
  /// Dùng [XFile] của image_picker vì trên web không có đường dẫn file thật;
  /// đọc thẳng bytes là cách chạy được cả web lẫn Android/iOS.
  Future<String> uploadImage(XFile file) async {
    final bytes = await file.readAsBytes();

    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: file.name.isEmpty ? 'image.jpg' : file.name,
      ),
    });

    final res = await _dio.post(
      '/uploads/images',
      data: form,
      // Ghi đè Content-Type mặc định application/json của ApiClient,
      // để Dio tự đặt multipart/form-data kèm boundary.
      options: Options(contentType: 'multipart/form-data'),
    );

    return (res.data['data'] as Map<String, dynamic>)['url'] as String;
  }
}
