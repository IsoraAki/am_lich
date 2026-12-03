# Rà và chỉnh giao diện Âm Lịch

Chế độ `treat`, mức chỉnh nhẹ. Phạm vi là đọc ngày hiện tại và tra ngày trong tháng trên ứng dụng Flutter cho Android và iOS. Đối chiếu cùng ngày trên máy ảo Android trước và sau khi chỉnh.

Điểm trước và sau theo thang của skill, đây là đánh giá định tính.

| Tiêu chí | Trước | Sau | Nhận xét |
| --- | ---: | ---: | --- |
| Thao tác chính | 3 | 3 | Nút hôm nay, mũi tên, tab và chọn ngày vẫn ở vị trí quen thuộc. Lời nhắc cài pin ban đầu vẫn có thể làm gián đoạn việc xem lịch. |
| Độ rõ dữ liệu | 3 | 4 | Ngày chính được ghi rõ là âm lịch. Chú thích giải thích dòng số nhỏ ở cả hai chế độ tháng. |
| Phù hợp nền tảng | 3 | 3 | Dùng thành phần Material và vùng an toàn hiện có trên cả hai nền tảng. |
| Trạng thái và tương tác | 3 | 3 | Giữ phản hồi khi chạm, trạng thái chọn, giới hạn điều hướng và mở chi tiết ngày. |
| Khả năng tiếp cận | 2 | 3 | Ô ngày có thao tác trong cây ngữ nghĩa. Kiểm tra cỡ chữ lớn, tương phản màu chữ và bố cục màn hình hẹp. |
| Đặc trưng sản phẩm | 2 | 3 | Tờ lịch âm có số ngày lớn và dải màu đổi theo ngày. Lưới tháng giữ nền từng ô và làm rõ ngày cuối tuần. |
| Tổng | 16 | 19 | |

## Những điểm đã chỉnh

- [Lịch ngày](../../lib/calendar/calendar_view.dart#L324). Thu gọn tờ lịch để thấy thêm Can Chi và giờ hoàng đạo, gom màu vào dải thứ và số ngày. Bỏ nền riêng của từng khung giờ. Ý kiến từ lượt xem độc lập dẫn tới nhãn âm lịch rõ hơn. Lượt kiểm tra iOS ở cỡ chữ cực lớn phát hiện hai chữ số bị tách dòng, nên giới hạn số ngày vào một dòng vừa chiều rộng.
- [Lịch tháng](../../lib/calendar/calendar_view.dart#L658). Theo phản hồi của người dùng, giữ nền riêng cho từng ô. Ngày thường dùng nền xám nhạt, cuối tuần dùng nền đỏ nhạt, ngày được chọn dùng nền đậm và ngày hiện tại có gạch dưới. Giữ biểu tượng lễ, hoàng đạo và hắc đạo. Dùng vùng chạm và nhãn đọc được cho ô ngày. Cho phép dòng ngày phụ xuống hàng khi cỡ chữ tăng.
- [Thanh trên cùng](../../lib/calendar/calendar_view.dart#L224). Giữ lối tắt về hôm nay ở cùng vị trí. Ở màn hình hẹp với chữ rất lớn, dùng biểu tượng có nhãn trợ năng để chừa chỗ cho tiêu đề.
- Khối tóm tắt ngày đặt ngày âm và ngày dương cạnh nhau. Theo yêu cầu của người dùng, mũi tên ‹ nằm bên trái và căn giữa theo chiều dọc. Toàn bộ khối mở chi tiết ngày.

## Xác minh và giới hạn

- Dựng bản Android debug và iOS Simulator. Chạy `flutter analyze` và 13 bài kiểm thử, gồm bố cục 320 × 568 và 834 × 1194 với chữ 2×.
- Kiểm tra chuyển âm/dương, đổi ngày/tháng, về hôm nay, chọn ô và mở chi tiết trên máy ảo Android. Xem Lịch ngày trên iPhone Simulator. Ứng dụng hiện dùng giao diện sáng khi hệ thống chuyển sang tối.
- Kiểm tra detector trước và sau. Cảnh báo chữ hoa giãn cách đã hết. Hai cảnh báo danh sách dựng trước vẫn xuất hiện do màn ngày có số chi tiết giới hạn và màn tháng có tối đa 42 ô.
- Chưa đo hiệu năng trên phần cứng, chưa kiểm tra trực tiếp bằng TalkBack hoặc VoiceOver. Kiểm tra ngữ nghĩa nút bằng widget test.
