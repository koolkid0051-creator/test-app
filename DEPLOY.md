# Triển khai CAHA HVAC V1 online

## 1. Supabase
1. Tạo một Supabase project.
2. Mở SQL Editor, chạy toàn bộ `supabase/schema.sql`.
3. Authentication > Users: tạo 1 user Admin bằng email của bạn.
4. Project Settings > API: lấy Project URL và anon key.
5. Project Settings > API keys: lấy service_role key, chỉ dùng ở server.

## 2. OneDrive / Microsoft Entra
1. Microsoft Entra admin center > App registrations > New registration.
2. Tạo client secret.
3. Cấp Microsoft Graph application permission phù hợp với OneDrive/SharePoint drive của doanh nghiệp và admin consent.
4. Xác định Drive ID sẽ lưu thư mục `CAHA_HVAC`.
5. Không bao giờ đưa client secret vào code frontend.

## 3. Vercel
1. Đưa source này lên GitHub repository riêng.
2. Vercel > Add New Project > import repository.
3. Thêm Environment Variables theo `.env.example`.
4. Deploy.
5. Mở URL Vercel, đăng nhập user Admin đã tạo trong Supabase.

## 4. Tên miền riêng (tùy chọn)
Vercel > Settings > Domains > thêm `app.cahatech.vn`, sau đó cấu hình DNS theo hướng dẫn của Vercel.

## 5. iPhone / iPad
Mở web bằng Safari > Share > Add to Home Screen. App có Web App Manifest và chạy ở chế độ standalone.

## 6. Quy tắc dữ liệu
- Supabase: dữ liệu nghiệp vụ, số liệu, trạng thái, quan hệ.
- OneDrive: file PDF, Excel, ảnh, bản vẽ, CO/CQ, nghiệm thu, hoàn công.
- Không dùng OneDrive như database.
