// lib/state/kho_bai_viet.dart
//
// QUẢN LÝ TRẠNG THÁI bằng ChangeNotifier — lớp có sẵn của Flutter,
// không cần cài thêm gói nào.
//
// Vì sao không dùng setState như các lab trước?
//   - setState chỉ vẽ lại ĐÚNG widget đang chứa nó. Khi ba màn hình cùng
//     cần biết "đang tải hay chưa", setState bắt bạn truyền cờ đó đi khắp nơi.
//   - ChangeNotifier tách DỮ LIỆU ra khỏi GIAO DIỆN: kho giữ dữ liệu và
//     gọi notifyListeners(); widget nào đang nghe thì tự vẽ lại.
//   - Kho là lớp Dart thuần nên unit test được, không cần dựng giao diện.

import 'package:flutter/foundation.dart';

import '../data/dich_vu_api.dart';
import '../models/bai_viet.dart';

enum TrangThai { banDau, dangTai, xong, loi }

class KhoBaiViet extends ChangeNotifier {
  final DichVuApi _api;

  KhoBaiViet({DichVuApi? api}) : _api = api ?? DichVuApi();

  TrangThai _trangThai = TrangThai.banDau;
  List<BaiViet> _tatCa = const [];
  String _loi = '';
  String _tuKhoa = '';

  TrangThai get trangThai => _trangThai;
  String get loi => _loi;
  String get tuKhoa => _tuKhoa;

  /// Danh sách ĐÃ LỌC để màn hình vẽ. Việc lọc nằm ở đây, không nằm trong
  /// build() của widget — build() có thể bị gọi hàng chục lần mỗi giây.
  List<BaiViet> get danhSach {
    if (_tuKhoa.trim().isEmpty) return _tatCa;
    final k = _tuKhoa.toLowerCase();
    return _tatCa
        .where((b) =>
            b.tieuDe.toLowerCase().contains(k) ||
            b.noiDung.toLowerCase().contains(k))
        .toList();
  }

  int get tongSo => _tatCa.length;

  Future<void> tai({bool lamMoi = false}) async {
    // Đang tải rồi thì đừng gọi chồng lên nhau.
    if (_trangThai == TrangThai.dangTai) return;

    // Khi kéo để làm mới, giữ nguyên danh sách cũ trên màn hình
    // thay vì xóa trắng rồi hiện vòng xoay — người dùng đỡ chói mắt.
    if (!lamMoi) {
      _trangThai = TrangThai.dangTai;
      notifyListeners();
    }

    try {
      final kq = await _api.layDanhSach();
      _tatCa = kq;
      _loi = '';
      _trangThai = TrangThai.xong;
    } on LoiMang catch (e) {
      _loi = e.thongDiep;
      // Có dữ liệu cũ thì vẫn hiện, chỉ báo lỗi bằng SnackBar.
      _trangThai = _tatCa.isEmpty ? TrangThai.loi : TrangThai.xong;
    } catch (e) {
      _loi = 'Lỗi không lường trước: $e';
      _trangThai = _tatCa.isEmpty ? TrangThai.loi : TrangThai.xong;
    }
    notifyListeners();
  }

  void datTuKhoa(String v) {
    if (v == _tuKhoa) return;
    _tuKhoa = v;
    notifyListeners();
  }

  void xoaLoi() {
    if (_loi.isEmpty) return;
    _loi = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _api.dong();
    super.dispose();
  }
}