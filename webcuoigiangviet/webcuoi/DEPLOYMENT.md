# Triển khai thiệp cưới lên Vercel

Domain chính: `https://webcuoihuonggiangquocviet.vercel.app`.
Flutter Web phục vụ tại `/` và Express phục vụ tại `/api` trên cùng domain.

## Cấu hình project

- Đưa cấu hình mới lên nhánh Production đã kết nối với Vercel. Trong deployment, kiểm tra commit có cả `vercel.json` ở gốc và `api/router.js`.
- Đặt **Root Directory** tại gốc repository, nơi chứa `vercel.json`, `api/`, `server/` và `webcuoigiangviet/`.
- Chọn Framework Preset **Other**. Dùng lệnh cài đặt, lệnh build và thư mục đầu ra trong `vercel.json` ở gốc repository.
- Gán domain `webcuoihuonggiangquocviet.vercel.app` cho project.
- Đặt `MONGODB_URI` và các biến SMTP hoặc quản trị cần thiết trong **Environment Variables** của Vercel. Tên biến có trong `server/.env.example`.
- Bản build mặc định dùng `API_BASE_URL=https://webcuoihuonggiangquocviet.vercel.app/api` và mã thiệp `quoc-viet-huong-giang`. Kiểm tra các biến ghi đè `API_BASE_URL`, `INVITATION_SLUG` và `CORS_ORIGINS` nếu project đã có cấu hình cũ.
- Database production cần bản ghi thiệp `quoc-viet-huong-giang`. Lệnh `npm run seed:wedding-album` trong `server/` tạo bản ghi nếu còn thiếu, bằng kết nối MongoDB của môi trường đang chạy lệnh.

## Chạy local

Khởi động API trong thư mục `server`:

```powershell
npm run dev
```

Trong VS Code, chọn **Thiệp cưới local (Chrome)** hoặc chạy từ thư mục Flutter:

```powershell
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://localhost:3000/api
```

## Kiểm tra sau khi triển khai

```powershell
curl.exe -i https://webcuoihuonggiangquocviet.vercel.app/api/health
curl.exe -i "https://webcuoihuonggiangquocviet.vercel.app/api/invitations/quoc-viet-huong-giang/album/likes?visitorId=00000000000000000000000000000000"
```

Hai URL API cần trả HTTP 200 với JSON. Mở trang chủ để kiểm tra ảnh chia sẻ, sổ lưu bút và bảng lượt yêu thích.

Nếu trang chủ trả `application/javascript` chứa mã `server/index.js` và `/api/health` trả `NOT_FOUND`, hãy kiểm tra lại Root Directory và Output Directory của project. Trang chủ phải trả HTML từ bản build Flutter. Đổi Root Directory xong cần triển khai lại từ commit chứa cấu hình mới.

Lệnh cài đặt trong `vercel.json` in thư mục làm việc và kiểm tra đường dẫn script trước khi gọi Bash. Trên Vercel, để trống **Root Directory** để dùng gốc repository. Tắt **Install Command Override** để dùng lệnh trong commit mới. Nếu script đã bắt đầu chạy, log có bốn bước đánh số và ghi rõ bước, lệnh thất bại cùng mã thoát.
