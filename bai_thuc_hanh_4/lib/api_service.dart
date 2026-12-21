import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

// Chứa kết quả trả về khi bấm Đăng nhập hoặc Đăng ký
class KetQuaAuth {
  final bool thanhCong;
  final String thongBao;

  const KetQuaAuth({
    required this.thanhCong,
    required this.thongBao,
  });
}

// Bước 1 đề cương: Gọi GET lấy 1 câu về mèo
Future<String?> getRandomFact() async {
  final url = Uri.parse('https://catfact.ninja/fact');

  try {
    final response = await http.get(url).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return data['fact']?.toString();
    } else {
      throw Exception('Server báo lỗi mã ${response.statusCode}');
    }
  } on TimeoutException {
    throw Exception('Chờ quá 10 giây không tải được. Kiểm tra mạng nhé.');
  } on http.ClientException {
    throw Exception('Không kết nối được mạng hoặc bị chặn truy cập.');
  }
}

// Lấy câu báo lỗi từ dữ liệu server trả về
String _layLoiTuServer(http.Response res) {
  try {
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (data is Map && data['error'] != null) {
      return 'Lỗi ${res.statusCode}: ${data['error']}';
    }
  } catch (_) {}
  return 'Server báo lỗi mã ${res.statusCode}';
}

// Bước 3 đề cương: Gọi POST Đăng ký lên reqres.in
Future<KetQuaAuth> registerAPI(String email, String password) async {
  final url = Uri.parse('https://reqres.in/api/register');

  try {
    final response = await http
        .post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
      }),
    )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200 || response.statusCode == 201) {
      return const KetQuaAuth(
        thanhCong: true,
        thongBao: 'Đăng ký thành công!',
      );
    }
    return KetQuaAuth(
      thanhCong: false,
      thongBao: _layLoiTuServer(response),
    );
  } on TimeoutException {
    return const KetQuaAuth(
      thanhCong: false,
      thongBao: 'Chờ quá 10 giây không thấy server trả lời.',
    );
  } on http.ClientException {
    return const KetQuaAuth(
      thanhCong: false,
      thongBao: 'Không kết nối được server. Kiểm tra mạng nhé.',
    );
  } catch (e) {
    return KetQuaAuth(
      thanhCong: false,
      thongBao: 'Lỗi: $e',
    );
  }
}

// Bước 3 đề cương: Gọi POST Đăng nhập lên reqres.in
Future<KetQuaAuth> loginAPI(String email, String password) async {
  final url = Uri.parse('https://reqres.in/api/login');

  try {
    final response = await http
        .post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
      }),
    )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return const KetQuaAuth(
        thanhCong: true,
        thongBao: 'Đăng nhập thành công!',
      );
    }
    return KetQuaAuth(
      thanhCong: false,
      thongBao: _layLoiTuServer(response),
    );
  } on TimeoutException {
    return const KetQuaAuth(
      thanhCong: false,
      thongBao: 'Chờ quá 10 giây không thấy server trả lời.',
    );
  } on http.ClientException {
    return const KetQuaAuth(
      thanhCong: false,
      thongBao: 'Không kết nối được server. Kiểm tra mạng nhé.',
    );
  } catch (e) {
    return KetQuaAuth(
      thanhCong: false,
      thongBao: 'Lỗi: $e',
    );
  }
}