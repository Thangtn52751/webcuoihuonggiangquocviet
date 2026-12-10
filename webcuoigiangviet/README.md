# Website thiệp cưới

Ứng dụng Flutter Web nằm trong thư mục `webcuoi`.

## Chạy trên Chrome

Trong VS Code, nhấn F5 và chọn **Thiệp cưới (Chrome)**. Bạn cũng có thể chạy từ terminal ở thư mục gốc:

```powershell
cd webcuoi
flutter pub get
flutter run -d chrome --web-port=8080
```

Ứng dụng dùng API đã triển khai theo mặc định. Cổng 8080 khớp với origin local đã cấu hình trên backend.

## Kiểm tra và build

Chạy các lệnh sau trong thư mục `webcuoi`:

```powershell
flutter analyze
flutter test
flutter build web --release
```

Bản build nằm trong `webcuoi/build/web`. Xem [hướng dẫn triển khai](webcuoi/DEPLOYMENT.md) để cấu hình API và CORS.
