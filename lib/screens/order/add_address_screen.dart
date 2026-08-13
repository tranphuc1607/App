import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/order_provider.dart';
import '../../services/address_data_service.dart';
import '../../services/location_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/admin_unit_picker.dart';
import '../../widgets/common_widgets.dart';

/// Màn hình thêm địa chỉ giao hàng mới
class AddAddressScreen extends StatefulWidget {
  const AddAddressScreen({super.key});

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _streetController = TextEditingController();
  final _wardController = TextEditingController();
  final _districtController = TextEditingController();
  final _cityController = TextEditingController();
  bool _isDefault = false;
  bool _isLoading = false;

  final _locationService = LocationService();
  bool _locating = false;

  final _addressData = AddressDataService();

  /// Mã tỉnh/quận đang chọn, cần để tải cấp nhỏ hơn.
  int? _provinceCode;
  int? _districtCode;

  /// Bật khi không tải được danh sách hành chính: cho gõ tay để người dùng
  /// vẫn đặt được hàng thay vì bị chặn hoàn toàn.
  bool _manualEntry = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _streetController.dispose();
    _wardController.dispose();
    _districtController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  /// Ô địa chỉ dạng chọn: chạm vào mở bảng danh sách có ô lọc.
  /// Khi không tải được dữ liệu hành chính thì chuyển thành ô gõ tay.
  Widget _pickerField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required VoidCallback onTap,
    String? requiredMsg,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: !_manualEntry,
      onTap: _manualEntry ? null : onTap,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        suffixIcon: _manualEntry
            ? null
            : const Icon(Icons.keyboard_arrow_down, color: AppTheme.textHint),
      ),
      validator: requiredMsg == null
          ? null
          : (v) => (v == null || v.trim().isEmpty) ? requiredMsg : null,
    );
  }

  /// Xử lý kết quả bảng chọn. Trả false nếu người dùng chuyển sang gõ tay.
  bool _handlePicked(AdminUnit? picked) {
    if (picked == null) return false;
    if (picked.code == AdminUnitPickerResult.manualCode) {
      setState(() => _manualEntry = true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Đã chuyển sang nhập tay. Bạn tự gõ địa chỉ nhé.'),
      ));
      return false;
    }
    return true;
  }

  Future<void> _pickProvince() async {
    final picked = await showAdminUnitPicker(
      context: context,
      title: 'Chọn Tỉnh/Thành phố',
      currentName: _cityController.text.trim(),
      loader: _addressData.getProvinces,
    );
    if (!mounted || !_handlePicked(picked)) return;
    setState(() {
      _cityController.text = picked!.name;
      _provinceCode = picked.code;
      // Đổi tỉnh thì quận và phường cũ không còn hợp lệ
      _districtController.clear();
      _wardController.clear();
      _districtCode = null;
    });
  }

  Future<void> _pickDistrict() async {
    if (_provinceCode == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Vui lòng chọn Tỉnh/Thành phố trước'),
        backgroundColor: AppTheme.warning,
      ));
      return;
    }
    final picked = await showAdminUnitPicker(
      context: context,
      title: 'Chọn Quận/Huyện',
      currentName: _districtController.text.trim(),
      loader: () => _addressData.getDistricts(_provinceCode!),
    );
    if (!mounted || !_handlePicked(picked)) return;
    setState(() {
      _districtController.text = picked!.name;
      _districtCode = picked.code;
      _wardController.clear();
    });
  }

  Future<void> _pickWard() async {
    if (_districtCode == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Vui lòng chọn Quận/Huyện trước'),
        backgroundColor: AppTheme.warning,
      ));
      return;
    }
    final picked = await showAdminUnitPicker(
      context: context,
      title: 'Chọn Phường/Xã',
      currentName: _wardController.text.trim(),
      loader: () => _addressData.getWards(_districtCode!),
    );
    if (!mounted || !_handlePicked(picked)) return;
    setState(() => _wardController.text = picked!.name);
  }

  /// Điền sẵn địa chỉ từ vị trí. Ưu tiên GPS cho ra tận số nhà;
  /// nếu bị từ chối quyền thì lùi về tra IP, chỉ điền được tỉnh/thành.
  Future<void> _fillFromLocation() async {
    setState(() => _locating = true);
    GuessedAddress? guess;
    String? note;

    try {
      guess = await _locationService.fromDeviceLocation();
    } catch (_) {
      guess = null;
    }

    if (guess == null || guess.isEmpty) {
      guess = await _locationService.fromIpAddress();
      note = guess == null
          ? null
          : 'Không lấy được vị trí chính xác nên chỉ điền được tỉnh/thành theo IP.';
    }

    if (!mounted) return;
    setState(() => _locating = false);

    if (guess == null || guess.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Không xác định được vị trí. Vui lòng nhập tay.'),
        backgroundColor: AppTheme.error,
      ));
      return;
    }

    // Chỉ điền vào ô còn trống, không ghi đè thứ người dùng đã gõ
    void fill(TextEditingController c, String? v) {
      if (v != null && v.isNotEmpty && c.text.trim().isEmpty) c.text = v;
    }

    fill(_streetController, guess.street);
    fill(_wardController, guess.ward);
    fill(_districtController, guess.district);
    fill(_cityController, guess.city);
    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(note ??
          'Đã điền theo vị trí hiện tại. Kiểm tra lại số nhà trước khi lưu.'),
      backgroundColor: guess.precise ? AppTheme.success : AppTheme.warning,
      duration: const Duration(seconds: 4),
    ));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final body = {
      'recipientName': _nameController.text.trim(),
      'recipientPhone': _phoneController.text.trim(),
      'street': _streetController.text.trim(),
      'ward': _wardController.text.trim().isEmpty ? null : _wardController.text.trim(),
      'district': _districtController.text.trim().isEmpty ? null : _districtController.text.trim(),
      'city': _cityController.text.trim(),
      'isDefault': _isDefault,
    };

    final success = await context.read<OrderProvider>().addAddress(body);
    setState(() => _isLoading = false);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã thêm địa chỉ thành công!'),
          backgroundColor: AppTheme.success,
        ),
      );
      Navigator.pop(context);
    } else {
      final err = context.read<OrderProvider>().errorMessage ?? 'Thêm địa chỉ thất bại';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppTheme.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Thêm địa chỉ mới')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thông tin người nhận
              _buildSectionTitle('Thông tin người nhận'),
              const SizedBox(height: 12),

              _buildLabel('Họ và tên *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  hintText: 'Nguyễn Văn A',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên' : null,
              ),
              const SizedBox(height: 14),

              _buildLabel('Số điện thoại *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: '0901234567',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Vui lòng nhập số điện thoại';
                  if (!RegExp(r'^(0[0-9]{9})$').hasMatch(v)) return 'Số điện thoại không hợp lệ';
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Địa chỉ
              _buildSectionTitle('Địa chỉ giao hàng'),
              const SizedBox(height: 10),

              // Điền nhanh theo vị trí, đỡ phải gõ tay 4 ô
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _locating ? null : _fillFromLocation,
                  icon: _locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppTheme.primary),
                        )
                      : const Icon(Icons.my_location, size: 18),
                  label: Text(_locating
                      ? 'Đang xác định vị trí...'
                      : 'Dùng vị trí hiện tại'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                    side: const BorderSide(color: AppTheme.primary),
                    minimumSize: const Size(double.infinity, 46),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6, bottom: 14),
                child: Text(
                  'Chỉ điền vào ô còn trống. Hãy kiểm tra lại số nhà trước khi lưu.',
                  style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                ),
              ),

              // Thứ tự chọn từ lớn đến nhỏ: tỉnh -> quận/huyện -> phường/xã,
              // vì cấp sau phụ thuộc cấp trước.
              _buildLabel('Tỉnh/Thành phố *'),
              const SizedBox(height: 6),
              _pickerField(
                controller: _cityController,
                hint: 'Chọn tỉnh/thành phố',
                icon: Icons.location_city_outlined,
                requiredMsg: 'Vui lòng chọn tỉnh/thành phố',
                onTap: _pickProvince,
              ),
              const SizedBox(height: 14),

              _buildLabel('Quận/Huyện'),
              const SizedBox(height: 6),
              _pickerField(
                controller: _districtController,
                hint: _cityController.text.trim().isEmpty
                    ? 'Chọn tỉnh/thành phố trước'
                    : 'Chọn quận/huyện',
                icon: Icons.map_outlined,
                onTap: _pickDistrict,
              ),
              const SizedBox(height: 14),

              _buildLabel('Phường/Xã'),
              const SizedBox(height: 6),
              _pickerField(
                controller: _wardController,
                hint: _districtController.text.trim().isEmpty
                    ? 'Chọn quận/huyện trước'
                    : 'Chọn phường/xã',
                icon: Icons.holiday_village_outlined,
                onTap: _pickWard,
              ),
              const SizedBox(height: 14),

              _buildLabel('Số nhà, tên đường *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _streetController,
                decoration: const InputDecoration(
                  hintText: '123 Đường ABC',
                  prefixIcon: Icon(Icons.home_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập địa chỉ' : null,
              ),
              const SizedBox(height: 20),

              // Đặt làm mặc định
              GestureDetector(
                onTap: () => setState(() => _isDefault = !_isDefault),
                child: Row(
                  children: [
                    Checkbox(
                      value: _isDefault,
                      onChanged: (v) => setState(() => _isDefault = v ?? false),
                      activeColor: AppTheme.primary,
                    ),
                    const Text('Đặt làm địa chỉ mặc định'),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Nút lưu
              LoadingButton(
                label: 'Lưu địa chỉ',
                isLoading: _isLoading,
                onPressed: _save,
                icon: Icons.save_outlined,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 16,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
    );
  }
}
