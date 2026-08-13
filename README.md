# Drink Order App

Ứng dụng đặt đồ uống viết bằng **Flutter**, mở bằng **Android Studio**.

Backend nằm ở repo riêng: **drink-order-api** — **chạy backend trước** rồi mới chạy app.

---

## Yêu cầu

- **Flutter SDK 3.44+** (kèm Dart 3.12) — https://docs.flutter.dev/get-started/install/windows
- **Android Studio** + plugin **Flutter** và **Dart** (Settings → Plugins → Marketplace)
- Một emulator Android, hoặc điện thoại thật bật USB debugging

Kiểm tra máy đã đủ chưa:

```bash
flutter doctor
```

Cảnh báo về *Visual Studio* bỏ qua được — nó chỉ cần khi build app Windows desktop.

## Chạy

```bash
git clone <url-repo-nay>
cd drink-order-app
flutter pub get
flutter run
```

Hoặc mở thư mục bằng Android Studio → chọn thiết bị → bấm ▶ Run.

> **Chọn đúng thiết bị.** Ô chọn thiết bị cạnh nút ▶ mặc định có thể đang là
> **Windows (desktop)**. Build Windows cần Visual Studio kèm bộ công cụ C++, thiếu là lỗi
> `Unable to find suitable Visual Studio toolchain`. Hãy chọn emulator Android hoặc Chrome.

## Trỏ app vào backend

| Chạy trên | Địa chỉ API | Cần làm gì |
|---|---|---|
| Emulator Android | `http://10.0.2.2:8081/api/v1` | mặc định, không cần chỉnh |
| Chrome / web | `http://localhost:8081/api/v1` | phải truyền `--dart-define` |
| Điện thoại thật | `http://<IP-máy-tính>:8081/api/v1` | phải truyền `--dart-define` |

`10.0.2.2` là địa chỉ localhost của máy tính **nhìn từ trong emulator**. Dùng nó ở Chrome sẽ
không kết nối được và báo timeout sau 15 giây.

```bash
# Chrome
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8081/api/v1

# Điện thoại thật cùng WiFi (đổi IP bằng lệnh ipconfig)
flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8081/api/v1
```

Không cần sửa code — giá trị đọc từ `String.fromEnvironment` trong `lib/utils/constants.dart`.
Trong Android Studio, thêm cờ đó ở **Run → Edit Configurations → Additional run args**.

## Đăng nhập

Backend tạo sẵn tài khoản quản trị khi chạy lần đầu:

```
admin@drinkorder.com / 123456
```

Khách hàng thì bấm **Đăng ký ngay** ở màn đăng nhập để tạo tài khoản mới (luôn là quyền
khách hàng).

Đăng nhập bằng tài khoản admin sẽ thấy thêm mục **Cá nhân → Quản trị → Trang quản trị**,
gồm 4 phần: Tổng quan (doanh thu, thống kê đơn), Quản lý đơn hàng, Quản lý thực đơn
(thêm/sửa món, tải ảnh) và Quản lý người dùng. Khách hàng thường không thấy mục này.

## Cấu trúc

```
lib/
├── main.dart
├── models/       # Model dữ liệu
├── screens/      # Màn hình (có thư mục admin riêng)
├── services/     # Gọi API (dio)
├── providers/    # State management (provider)
├── widgets/      # Widget tái sử dụng
└── utils/        # Hằng số, helper
```

## Thư viện chính

| Thư viện | Dùng để |
|---|---|
| `dio` | gọi API, gắn JWT tự động |
| `provider` | quản lý state |
| `shared_preferences` | lưu token và lịch sử tìm kiếm |
| `cached_network_image` | hiển thị ảnh món có cache |
| `image_picker` | admin chọn ảnh để tải lên |
| `geolocator` | lấy vị trí để điền nhanh địa chỉ giao hàng |
| `flutter_localizations` | tiếng Việt cho lịch chọn ngày |
| `intl` | định dạng tiền và ngày giờ |

---

## Lỗi hay gặp

**Thêm thư viện mới xong chạy báo `MissingPluginException`** — Flutter còn giữ cache build
cũ nên plugin mới không được đăng ký, và nó **im lặng không báo gì lúc build**, chỉ lỗi khi
chạy. Sau mỗi lần thêm plugin, phải:

```bash
flutter clean
flutter pub get
```

rồi mới build lại. Đây là lỗi dễ mất thời gian nhất khi làm việc với repo này.

**`Building with plugins requires symlink support`** — bật Developer Mode:

```bash
start ms-settings:developers
```

**`IllegalArgumentException: this and base files have different roots`** — pub cache và
project nằm khác ổ đĩa (ví dụ cache ở `C:` còn project ở `D:`). Kotlin incremental compiler
không xử lý được. Đưa cache về cùng ổ với project:

```powershell
[Environment]::SetEnvironmentVariable('PUB_CACHE','D:\pub-cache','User')
```

rồi mở lại terminal/IDE và chạy `flutter clean; flutter pub get`.

**`Storage ... is already registered`** — Kotlin daemon treo từ lần build hỏng trước:

```bash
cd android && ./gradlew --stop
cd .. && flutter clean
```

**App báo "Chưa đăng nhập hoặc token không hợp lệ"** — token sống 24 giờ, hết hạn thì app
tự đưa về màn đăng nhập. Chỉ cần đăng nhập lại.
