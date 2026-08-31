# CAHA HVAC V1

Starter web app cho quản lý dự án HVAC theo ProjectID.

## Kiến trúc

- Next.js: web app chạy online.
- Supabase/PostgreSQL: dữ liệu nghiệp vụ.
- Supabase Realtime: cập nhật dữ liệu giữa nhiều thiết bị.
- Microsoft Graph + OneDrive: file, ảnh, bản vẽ, hợp đồng, hồ sơ.
- Vercel (khuyến nghị): triển khai web.

## Nguyên tắc lưu dữ liệu

Không dùng OneDrive làm database.

**Supabase**
- project
- BOQ
- ngân sách
- tiến độ
- nhật ký
- thu/chi
- công nợ
- metadata tài liệu

**OneDrive**
- PDF hợp đồng
- ảnh hiện trường
- bản vẽ
- shopdrawing
- CO/CQ
- nghiệm thu
- hoàn công
- file bảo hành

App lưu `onedrive_item_id` để liên kết bản ghi trong database với file thật.

## Cấu trúc thư mục OneDrive đề xuất

CAHA_HVAC/
  CAHA-2026-001/
    01_HOP_DONG/
    02_BAO_GIA_BOQ/
    03_SHOPDRAWING/
    04_THI_CONG_HINH_ANH/
    05_CO_CQ/
    06_NGHIEM_THU/
    07_HOAN_CONG/
    08_HOA_DON_THANH_TOAN/
    09_BAO_HANH/

## Chạy local

1. Cài Node.js.
2. Copy `.env.example` thành `.env.local`.
3. Điền thông tin Supabase và Microsoft Entra ID.
4. Chạy schema trong `supabase/schema.sql`.
5. `npm install` (bao gồm thư viện `xlsx` để import BOQ)
6. `npm run dev`
7. Mở http://localhost:3000

## OneDrive / Microsoft Entra

Tạo App Registration trong Microsoft Entra ID.

Backend cần quyền Microsoft Graph phù hợp với mô hình OneDrive/SharePoint của doanh nghiệp. Không đưa Client Secret xuống frontend.

V1 hiện có helper upload file nhỏ. File lớn nên dùng Microsoft Graph Upload Session.

## Realtime

Ở giai đoạn đầu có thể subscribe bằng Supabase Postgres Changes.
Khi hệ thống mở rộng nhiều user, chuyển các event chính sang Realtime Broadcast.

## Trạng thái hiện tại

Đã dựng:
- Dashboard đọc dữ liệu Supabase (fallback demo khi chưa cấu hình)
- Đăng nhập 1 Admin bằng Supabase Auth
- Khách hàng: danh sách + thêm mới
- Dự án: danh sách + tạo mới + ProjectID tự gợi ý
- Chi tiết ProjectID
- SQL schema V1
- Supabase client
- OneDrive upload backend
- API metadata tài liệu

Tiếp theo:
- Sửa/xóa dự án và khách hàng
- Hợp đồng + điều khoản thanh toán + ghi nhận thu tiền
- BOQ import Excel
- Ngân sách baseline/revision
- Nhật ký + upload ảnh OneDrive
- Thu/chi + công nợ
- Realtime subscriptions


## Cập nhật vòng 3

Đã bổ sung:
- Danh sách hợp đồng theo ProjectID
- Tạo hợp đồng
- Đồng bộ tổng giá trị hợp đồng về bảng projects
- Điều khoản thanh toán nhiều đợt
- Ghi nhận thu tiền theo từng đợt
- Tự tính đã thu / còn phải thu / tỷ lệ thu
- Trạng thái Chờ thu / Thu một phần / Đã thu đủ / Quá hạn
- Lịch sử thu tiền

## V1.3 - BOQ / Budget / Cost Control

Đã bổ sung:
- BOQ thủ công theo ProjectID.
- Đơn giá bán + giá vốn dự toán theo từng BOQ item.
- Cập nhật khối lượng thực tế / nghiệm thu.
- Chốt Budget Baseline theo revision R00, R01...
- Lịch sử revision ngân sách.
- Ghi nhận chi phí thực tế, gắn với BOQ hoặc chi phí chung.
- Forecast Cost = Actual Cost + khối lượng còn lại × giá vốn dự toán.
- Planned Profit / Forecast Profit / Margin trên từng dự án.

Tiếp theo:
- Import BOQ từ Excel.
- Purchase Order / cam kết chi.
- Nhật ký công trường tự cập nhật actual_qty.
- Dashboard cảnh báo vượt ngân sách theo BOQ.

## V1.4 — Realtime + Excel BOQ + Purchasing

Đã bổ sung:
- Global realtime refresh bằng Supabase Postgres Changes cho các bảng vận hành chính.
- SQL tự thêm các bảng vào publication `supabase_realtime` khi chạy schema.
- Import BOQ trực tiếp từ `.xlsx/.xls`, tối đa 3.000 dòng/lần và 10 MB/file.
- API tải file mẫu `CAHA_HVAC_BOQ_Mau.xlsx` ngay từ app.
- Nhà cung cấp.
- Purchase Order (PO): Draft → Approved → Ordered → Partial → Received / Cancelled.
- Chi tiết PO liên kết từng dòng với BOQ.
- Theo dõi số lượng đã nhận.
- Committed Cost từ PO.
- Chi phí thực tế có thể gắn với PO để giảm phần cam kết chưa ghi nhận.
- Forecast V1.4: `Actual Cost + max(Outstanding Committed Cost, Remaining Baseline Cost)`.

### Vì sao công thức Forecast dùng `max`
Nếu giá trị PO còn cam kết thấp hơn ngân sách phần việc còn lại, hệ thống vẫn giữ ETC theo baseline. Nếu PO đã ký cao hơn baseline còn lại, hệ thống nâng forecast lên ngay. Cách này tránh cộng trùng PO và ETC trong V1.

### Realtime
V1 dùng `postgres_changes` vì hệ thống hiện có một Admin và khối lượng ghi nhỏ. Khi mở rộng nhiều người dùng/công trình, các event nhiều tần suất (nhật ký, ảnh, tiến độ) sẽ chuyển sang Supabase Realtime Broadcast.

## V1.5 - Tiến độ & Nhật ký hiện trường

Đã bổ sung:
- Tạo công việc/WBS đơn giản theo ProjectID.
- Nhật ký ngày: ngày, khu vực, nhân công, mô tả, vướng mắc.
- Gắn nhật ký với Task và BOQ item.
- Khối lượng nhật ký tự cộng thành `boq_items.actual_qty`.
- Tiến độ thực tế dự án tự tính theo BOQ có trọng số giá trị hợp đồng.
- Tải ảnh/PDF minh chứng lên OneDrive từ nhật ký.
- Metadata tài liệu liên kết ProjectID + Task + BOQ + Daily Log.
- Trang xem nhật ký, sản lượng BOQ và tài liệu hiện trường.


## V1.6
- CDE / Document Register
- Revision R00/R01...
- Workflow gửi duyệt / yêu cầu sửa / approved / rejected
- Lịch sử phê duyệt
- Nghiệm thu / pressure test / vacuum / drain test / commissioning / air balancing
- Warranty tickets

- Equipment register: code, type, brand, model, serial, location, install/warranty dates.


## V1.8 — Final operations layer
- Dashboard điều hành doanh nghiệp.
- Trung tâm cảnh báo: chậm tiến độ, margin thấp, công nợ quá hạn, hồ sơ pending/revise, QA/QC fail, bảo hành mở.
- Tài chính/công nợ toàn công ty theo ProjectID.
- Danh bạ nhà cung cấp toàn cục.
- Phát sinh/Variation: đề xuất, gửi, duyệt, từ chối; theo dõi doanh thu và cost impact.
- Bàn giao & quyết toán: checklist nghiệm thu, hồ sơ, tài chính, thiết bị; giá trị quyết toán và giữ lại bảo hành.
- Web App Manifest để cài lên Home Screen.
- `DEPLOY.md` hướng dẫn đưa app lên Supabase + OneDrive + Vercel.

### Phạm vi V1 hoàn chỉnh
Khách hàng → Project → Hợp đồng/đợt thu → BOQ → Budget baseline/revision → Purchasing/PO → Actual/Committed/Forecast → Tiến độ/Nhật ký/ảnh → CDE/Revision/Approval → QA/QC/Commissioning → Equipment/Serial → Variation → Quyết toán/Bàn giao → Bảo hành → Dashboard/Cảnh báo.
