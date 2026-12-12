# Vui Học Nhí

Ứng dụng Flutter (Android) ôn luyện Tin học và Công nghệ lớp 3, 4, 5. Chạy offline, không cần đăng nhập.

## Lấy file APK

### Cách 1: để GitHub build (không cần cài gì)
1. Đăng nhập github.com, tạo repository mới.
2. Tải lên **toàn bộ nội dung** thư mục `tin_hoc_nhi`, gồm cả thư mục ẩn `.github`
   (nên dùng GitHub Desktop; kéo thả trên web có thể bỏ sót thư mục ẩn).
3. Mở tab **Actions** → **Build APK** → chờ dấu tích xanh.
4. Mở lần chạy đó, tải **TinHocNhi-apk** ở mục Artifacts, giải nén, chép `app-release.apk`
   vào điện thoại và cài (cho phép "cài ứng dụng không rõ nguồn gốc").

### Cách 2: build trên máy tính
Cài Flutter và Android Studio, sau đó trong thư mục dự án:

    flutter create --platforms=android --org vn.tinhocnhi --project-name tin_hoc_nhi .
    python3 tool/patch_android.py
    flutter pub get
    flutter test
    flutter run              # chạy thử trên điện thoại
    flutter build apk --release

## Sửa / thêm câu hỏi
Tin học: `assets/data/lop3.txt`, `lop4.txt`, `lop5.txt`. Công nghệ: `cn3.txt`, `cn4.txt`, `cn5.txt`. Mỗi dòng một câu, các cột cách nhau bằng `|`.

| Dòng | Cách ghi |
|---|---|
| Chủ đề | `@số|Tên chủ đề` |
| Bài học | `#số bài|học kì|chủ đề|Tên bài` |
| Trắc nghiệm (2-4 đáp án) | `M|biểu tượng|Câu hỏi|Đáp án ĐÚNG|Sai 1|Sai 2|Sai 3|Giải thích` |
| Đúng / Sai | `T|biểu tượng|Câu hỏi|D hoặc S|Giải thích` |
| Nối cặp | `G|biểu tượng|Yêu cầu|trái=phải;trái=phải` |
| Sắp xếp | `O|biểu tượng|Yêu cầu|bước 1>bước 2>bước 3|Giải thích` |

Đáp án được trộn tự động khi hiển thị. Không dùng `|` trong nội dung, không dùng `;` `=` trong
cặp ghép và `>` trong bước sắp xếp. Sau khi sửa, chạy `flutter test` để kiểm tra lỗi ghi.

## Quy tắc trong ứng dụng
- Sao: đúng từ 50% được 1 sao, từ 70% được 2 sao, từ 90% được 3 sao.
- Thi giữa kì: 15 câu / 20 phút, lấy nửa đầu số bài của học kì. Cuối kì: 20 câu / 25 phút.
- Sổ tay: câu làm sai được lưu lại, làm đúng thì tự xoá khỏi sổ.
- Giọng đọc dùng bộ đọc tiếng Việt có sẵn trên điện thoại.

## Lưu ý
- Tên bài bám theo sách *Kết nối tri thức với cuộc sống*. Câu hỏi do AI soạn, **giáo viên nên
  rà soát** trước khi cho học sinh dùng. Việc chia học kì có thể khác theo trường: sửa cột "học kì".
- Hình minh hoạ hiện là biểu tượng emoji, chưa có ảnh chụp nút lệnh.
- APK build bằng khoá thử nghiệm. Mỗi lần GitHub build dùng khoá khác nhau nên khi cập nhật
  phải gỡ bản cũ (mất tiến độ học). Muốn đưa lên Google Play cần tạo khoá ký riêng.
