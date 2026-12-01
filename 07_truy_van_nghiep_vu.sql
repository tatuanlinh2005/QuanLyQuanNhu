/* ============================================================================
   18 TRUY VẤN ĐÁP ỨNG CÁC CHỨC NĂNG NGHIỆP VỤ (MỤC 1.3.1 -> 1.3.6 ĐẶC TẢ)
   Hệ thống Quản lý Quân trang - Mô hình 22 bảng chuẩn BCNF
   ============================================================================ */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE QuanLyQuanTrang;
GO

SET NOCOUNT ON;
GO

/* ============================================================================
   NHÓM 1.3.1: QUẢN LÝ ĐƠN VỊ, QUÂN NHÂN VÀ NGƯỜI DÙNG
   ============================================================================ */

-- Q01: Thống kê quân số đang công tác theo tiểu đoàn, đại đội và nhóm đối tượng
PRINT N'--- Q01: Cơ cấu tiểu đoàn - đại đội và quân số theo nhóm đối tượng ---';
SELECT
    dv.MaDonVi,
    dv.TenDonVi,
    dv.CapDonVi,
    cha.TenDonVi AS DonViCapTren,
    COUNT(CASE WHEN qn.TrangThai = N'Đang công tác' THEN 1 END) AS TongDangCongTac,
    COUNT(CASE WHEN qn.TrangThai = N'Đang công tác' AND qn.DoiTuong = N'Sĩ quan' THEN 1 END) AS SiQuan,
    COUNT(CASE WHEN qn.TrangThai = N'Đang công tác' AND qn.DoiTuong = N'Quân nhân chuyên nghiệp' THEN 1 END) AS QNCN,
    COUNT(CASE WHEN qn.TrangThai = N'Đang công tác' AND qn.DoiTuong = N'Hạ sĩ quan - Binh sĩ' THEN 1 END) AS HSQ_BinhSi,
    COUNT(CASE WHEN qn.TrangThai = N'Đang công tác' AND qn.DoiTuong = N'Học viên' THEN 1 END) AS HocVien,
    COUNT(CASE WHEN qn.TrangThai <> N'Đang công tác' THEN 1 END) AS KhongCongTac
FROM dbo.DonVi dv
LEFT JOIN dbo.DonVi cha ON cha.MaDonVi = dv.MaDonViCha
LEFT JOIN dbo.QuanNhan qn ON qn.MaDonVi = dv.MaDonVi
GROUP BY dv.MaDonVi, dv.TenDonVi, dv.CapDonVi, cha.TenDonVi
ORDER BY dv.CapDonVi DESC, dv.MaDonVi;

-- Q02: Tra cứu hồ sơ quân nhân kèm thông số kích cỡ hiện hành theo đại đội
PRINT N'--- Q02: Hồ sơ quân nhân và kích cỡ hiện hành theo đại đội ---';
SELECT
    dv.MaDonVi,
    dv.TenDonVi,
    qn.MaQuanNhan,
    qn.HoTen,
    qn.CapBac,
    qn.DoiTuong,
    qt.MaQuanTrang,
    qt.TenQuanTrang,
    kc.TenKichCo
FROM dbo.QuanNhan qn
INNER JOIN dbo.DonVi dv ON dv.MaDonVi = qn.MaDonVi
LEFT JOIN dbo.ThongSoQuanNhan ts ON ts.MaQuanNhan = qn.MaQuanNhan
LEFT JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = ts.MaQuanTrang
LEFT JOIN dbo.DM_KichCo kc ON kc.MaKichCo = ts.MaKichCo
WHERE qn.TrangThai = N'Đang công tác'
ORDER BY dv.MaDonVi, qn.MaQuanNhan, qt.MaQuanTrang;

-- Q03: Truy vết thao tác lập, gửi báo cáo, duyệt và xuất kho theo tài khoản người dùng
PRINT N'--- Q03: Thống kê và liệt kê chứng từ theo tài khoản người dùng & vai trò ---';
SELECT
    nd.MaNguoiDung,
    nd.TenDangNhap,
    nd.HoTen,
    vt.TenVaiTro,
    dv.TenDonVi AS DonViPhuTrach,
    N'Tạo đợt cấp phát' AS NghiepVu,
    dcp.MaDotCapPhat AS MaChungTu,
    dcp.NgayTao AS ThoiDiem,
    dcp.TrangThai
FROM dbo.NguoiDung nd
INNER JOIN dbo.VaiTro vt ON vt.MaVaiTro = nd.MaVaiTro
INNER JOIN dbo.DonVi dv ON dv.MaDonVi = nd.MaDonVi
INNER JOIN dbo.DotCapPhat dcp ON dcp.NguoiTao = nd.MaNguoiDung
UNION ALL
SELECT
    nd.MaNguoiDung, nd.TenDangNhap, nd.HoTen, vt.TenVaiTro, dv.TenDonVi,
    N'Gửi báo cáo đại đội', bc.MaBaoCao, bc.NgayGui, bc.TrangThai
FROM dbo.NguoiDung nd
INNER JOIN dbo.VaiTro vt ON vt.MaVaiTro = nd.MaVaiTro
INNER JOIN dbo.DonVi dv ON dv.MaDonVi = nd.MaDonVi
INNER JOIN dbo.BaoCaoCapPhatDonVi bc ON bc.NguoiGui = nd.MaNguoiDung
UNION ALL
SELECT
    nd.MaNguoiDung, nd.TenDangNhap, nd.HoTen, vt.TenVaiTro, dv.TenDonVi,
    N'Lập phiếu nhập kho', pn.MaPhieuNhap, pn.NgayNhap, pn.TrangThai
FROM dbo.NguoiDung nd
INNER JOIN dbo.VaiTro vt ON vt.MaVaiTro = nd.MaVaiTro
INNER JOIN dbo.DonVi dv ON dv.MaDonVi = nd.MaDonVi
INNER JOIN dbo.PhieuNhapKho pn ON pn.NguoiLap = nd.MaNguoiDung
UNION ALL
SELECT
    nd.MaNguoiDung, nd.TenDangNhap, nd.HoTen, vt.TenVaiTro, dv.TenDonVi,
    N'Lập phiếu xuất kho', px.MaPhieuXuat, px.NgayLap, px.TrangThai
FROM dbo.NguoiDung nd
INNER JOIN dbo.VaiTro vt ON vt.MaVaiTro = nd.MaVaiTro
INNER JOIN dbo.DonVi dv ON dv.MaDonVi = nd.MaDonVi
INNER JOIN dbo.PhieuXuatKho px ON px.NguoiLap = nd.MaNguoiDung
ORDER BY MaNguoiDung, ThoiDiem DESC;

/* ============================================================================
   NHÓM 1.3.2: QUẢN LÝ DANH MỤC QUÂN TRANG VÀ TIÊU CHUẨN CẤP PHÁT
   ============================================================================ */

-- Q04: Tra cứu danh mục quân trang theo chủng loại và quy cách kích cỡ
PRINT N'--- Q04: Danh mục quân trang và quy cách kích cỡ ---';
SELECT
    MaQuanTrang,
    TenQuanTrang,
    ChungLoai,
    DonViTinh,
    CASE WHEN CoKichCo = 1 THEN N'Có kích cỡ riêng' ELSE N'Không áp dụng (KC_KAD)' END AS QuyCachKichCo,
    TrangThai
FROM dbo.DM_QuanTrang
ORDER BY ChungLoai, MaQuanTrang;

-- Q05: Tra cứu danh mục kích cỡ chuẩn và tổng tồn kho theo kích cỡ
PRINT N'--- Q05: Danh mục kích cỡ chuẩn và số lượng tồn đang quản lý ---';
SELECT
    kc.MaKichCo,
    kc.TenKichCo,
    kc.NhomKichCo,
    COUNT(DISTINCT tk.MaQuanTrang) AS SoMatHangCoTon,
    ISNULL(SUM(tk.SoLuong), 0) AS TongSoLuongTon
FROM dbo.DM_KichCo kc
LEFT JOIN dbo.TonKho tk ON tk.MaKichCo = kc.MaKichCo
GROUP BY kc.MaKichCo, kc.TenKichCo, kc.NhomKichCo
ORDER BY kc.NhomKichCo, kc.MaKichCo;

-- Q06: Tra cứu định mức tiêu chuẩn cấp phát và số quân nhân thuộc diện hưởng
PRINT N'--- Q06: Định mức tiêu chuẩn theo mặt hàng & đối tượng ---';
SELECT
    tc.MaTieuChuan,
    qt.MaQuanTrang,
    qt.TenQuanTrang,
    qt.DonViTinh,
    tc.DoiTuong,
    tc.SoLuongDinhMuc,
    tc.NienHan AS NienHanThang,
    COUNT(qn.MaQuanNhan) AS SoQuanNhanThuocDienHuong
FROM dbo.TieuChuanCapPhat tc
INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = tc.MaQuanTrang
LEFT JOIN dbo.QuanNhan qn
    ON qn.DoiTuong = tc.DoiTuong AND qn.TrangThai = N'Đang công tác'
GROUP BY tc.MaTieuChuan, qt.MaQuanTrang, qt.TenQuanTrang, qt.DonViTinh, tc.DoiTuong, tc.SoLuongDinhMuc, tc.NienHan
ORDER BY tc.DoiTuong, qt.MaQuanTrang;

-- Q07: Đối chiếu tiêu chuẩn và nhu cầu còn thiếu cho quân nhân (sử dụng TVF)
PRINT N'--- Q07: Đối chiếu tiêu chuẩn chi tiết cho QN001 và QN007 tại ngày 2026-12-01 ---';
SELECT * FROM dbo.fn_BangDoiChieuTieuChuanQuanNhan('QN001', '2026-12-01');
SELECT * FROM dbo.fn_BangDoiChieuTieuChuanQuanNhan('QN007', '2026-12-01');

/* ============================================================================
   NHÓM 1.3.3: QUẢN LÝ NHẬP QUÂN TRANG VÀ TỒN KHO
   ============================================================================ */

-- Q08: Danh sách nhà cung cấp và tổng hợp lượng hàng đã tiếp nhận
PRINT N'--- Q08: Nhà cung cấp và sản lượng đã nhập xác nhận ---';
SELECT
    ncc.MaNhaCungCap,
    ncc.TenNhaCungCap,
    ncc.SoDienThoai,
    COUNT(DISTINCT CASE WHEN pn.TrangThai = N'Đã xác nhận' THEN pn.MaPhieuNhap END) AS SoPhieuXacNhan,
    ISNULL(SUM(CASE WHEN pn.TrangThai = N'Đã xác nhận' THEN ct.SoLuong ELSE 0 END), 0) AS TongSoLuongDaNhap,
    MAX(CASE WHEN pn.TrangThai = N'Đã xác nhận' THEN pn.NgayNhap END) AS LanNhapGanNhat
FROM dbo.NhaCungCap ncc
LEFT JOIN dbo.PhieuNhapKho pn ON pn.MaNhaCungCap = ncc.MaNhaCungCap
LEFT JOIN dbo.ChiTietPhieuNhap ct ON ct.MaPhieuNhap = pn.MaPhieuNhap
GROUP BY ncc.MaNhaCungCap, ncc.TenNhaCungCap, ncc.SoDienThoai
ORDER BY TongSoLuongDaNhap DESC, ncc.MaNhaCungCap;

-- Q09: Danh sách phiếu nhập kho và chi tiết mặt hàng
PRINT N'--- Q09: Danh sách chứng từ nhập kho ---';
SELECT
    pn.MaPhieuNhap,
    pn.NgayNhap,
    pn.TrangThai,
    ncc.TenNhaCungCap,
    nd.HoTen AS NguoiLapPhieu,
    COUNT(ct.MaQuanTrang) AS SoDongChiTiet,
    ISNULL(SUM(ct.SoLuong), 0) AS TongSoLuongNhap
FROM dbo.PhieuNhapKho pn
INNER JOIN dbo.NhaCungCap ncc ON ncc.MaNhaCungCap = pn.MaNhaCungCap
INNER JOIN dbo.NguoiDung nd ON nd.MaNguoiDung = pn.NguoiLap
LEFT JOIN dbo.ChiTietPhieuNhap ct ON ct.MaPhieuNhap = pn.MaPhieuNhap
GROUP BY pn.MaPhieuNhap, pn.NgayNhap, pn.TrangThai, ncc.TenNhaCungCap, nd.HoTen
ORDER BY pn.NgayNhap DESC;

-- Q10: Tra cứu tồn kho hiện hành và cảnh báo mức tồn thấp (<= 15)
PRINT N'--- Q10: Tồn kho hiện hành và cảnh báo sắp hết ---';
SELECT
    MaKho,
    TenKho,
    MaQuanTrang,
    TenQuanTrang,
    ChungLoai,
    TenKichCo,
    SoLuong,
    DonViTinh,
    CASE WHEN SoLuong <= 15 THEN N'Cần nhập bổ sung' ELSE N'Đủ dự trữ' END AS CanhBaoTonKho
FROM dbo.vw_TonKhoHienHanh
ORDER BY SoLuong ASC, MaQuanTrang, MaKichCo;

/* ============================================================================
   NHÓM 1.3.4: QUẢN LÝ ĐỢT CẤP PHÁT VÀ TỔNG HỢP NHU CẦU
   ============================================================================ */

-- Q11: Theo dõi tình hình gửi báo cáo nhu cầu của các đại đội trong từng đợt
PRINT N'--- Q11: Tình hình nộp báo cáo nhu cầu của đại đội theo từng đợt ---';
SELECT *
FROM dbo.vw_BaoCaoNhuCauDonVi
ORDER BY MaDotCapPhat, MaDonVi;

-- Q12: Tổng hợp nhu cầu theo mặt hàng & kích cỡ của đợt DOT2026_02 và DOT2026_03 so với tồn kho
PRINT N'--- Q12: Tổng hợp nhu cầu theo kích cỡ & kiểm tra đáp ứng tồn kho ---';
SELECT * FROM dbo.fn_TongHopNhuCauTheoDot('DOT2026_02') ORDER BY MaQuanTrang, MaKichCo;
SELECT * FROM dbo.fn_TongHopNhuCauTheoDot('DOT2026_03') ORDER BY MaQuanTrang, MaKichCo;

-- Q13: So sánh SoLuongNhuCauChot, lượng đề nghị, phân bổ, đã xuất và thực nhận theo đợt
PRINT N'--- Q13: Tổng hợp chỉ tiêu từng đợt cấp phát (vw_TongHopDotCapPhat) ---';
SELECT *
FROM dbo.vw_TongHopDotCapPhat
ORDER BY MaDotCapPhat, MaQuanTrang;

/* ============================================================================
   NHÓM 1.3.5: QUẢN LÝ PHIẾU XUẤT VÀ CẤP PHÁT CÁ NHÂN
   ============================================================================ */

-- Q14: Đối chiếu phiếu xuất - phân bổ theo quân nhân - thực nhận (vw_TheoDoiPhanBoVaThucNhan)
PRINT N'--- Q14: Theo dõi phân bổ và thực nhận còn thiếu ---';
SELECT *
FROM dbo.vw_TheoDoiPhanBoVaThucNhan
WHERE SoLuongConThieu > 0
ORDER BY MaPhieuXuat, MaQuanNhan, MaQuanTrang;

-- Q15: Tra cứu lịch sử thực nhận cá nhân đầy đủ (sử dụng vw_LichSuCapPhatCaNhan kế thừa vw_CapPhatCaNhan)
PRINT N'--- Q15: Lịch sử cấp phát cá nhân (gồm kích cỡ & hạn sử dụng) ---';
SELECT
    MaCapPhat,
    NgayNhan,
    HanSuDung,
    TrangThaiSuDung,
    MaQuanNhan,
    TenQuanNhan,
    CapBac,
    TenDonVi,
    TenDot,
    MaPhieuXuat,
    TenQuanTrang,
    TenKichCo,
    SoLuongThucNhan,
    DonViTinh
FROM dbo.vw_LichSuCapPhatCaNhan
ORDER BY NgayNhan DESC, MaDonVi, MaQuanNhan;

/* ============================================================================
   NHÓM 1.3.6: THỐNG KÊ, BÁO CÁO VÀ THEO DÕI NIÊN HẠN
   ============================================================================ */

-- Q16: Thống kê tỷ lệ đáp ứng tiêu chuẩn theo đại đội (Multi-Statement TVF)
PRINT N'--- Q16: Tỷ lệ đáp ứng tiêu chuẩn theo từng đại đội tại 2026-12-01 ---';
SELECT * FROM dbo.fn_BaoCaoTyLeDapUngDonVi(NULL, '2026-12-01');

-- Q17: Đối chiếu Nhập - Xuất - Tồn toàn kỳ & Báo cáo Quý IV/2026
PRINT N'--- Q17: Đối chiếu Nhập - Xuất - Tồn toàn kỳ & Quý IV/2026 ---';
SELECT
    MaQuanTrang,
    TenQuanTrang,
    TenKichCo,
    TongNhap,
    TongXuat,
    TonTinhToan,
    TonHienHanh,
    SaiLechDoiChieu
FROM dbo.vw_NhapXuatTon
ORDER BY MaQuanTrang, MaKichCo;

EXEC dbo.sp_BaoCaoNhapXuatTon
    @TuNgay  = '2026-10-01T00:00:00',
    @DenNgay = '2026-12-31T23:59:59';

-- Q18: Xếp hạng tổng hợp thực nhận quân trang theo từng đại đội
PRINT N'--- Q18: Tổng hợp và xếp hạng mức thực nhận quân trang theo đại đội ---';
WITH TongHopDaiDoi AS (
    SELECT
        dv.MaDonVi,
        dv.TenDonVi,
        COUNT(DISTINCT ls.MaQuanNhan) AS SoQuanNhanDaNhan,
        COUNT(DISTINCT ls.MaPhieuXuat) AS SoPhieuDaNhan,
        ISNULL(SUM(ls.SoLuongThucNhan), 0) AS TongSoLuongThucNhan
    FROM dbo.DonVi dv
    LEFT JOIN dbo.vw_LichSuCapPhatCaNhan ls ON ls.MaDonVi = dv.MaDonVi
    WHERE dv.CapDonVi = N'Đại đội'
    GROUP BY dv.MaDonVi, dv.TenDonVi
)
SELECT
    MaDonVi,
    TenDonVi,
    SoQuanNhanDaNhan,
    SoPhieuDaNhan,
    TongSoLuongThucNhan,
    DENSE_RANK() OVER (ORDER BY TongSoLuongThucNhan DESC) AS ThuHangCapPhat
FROM TongHopDaiDoi
ORDER BY ThuHangCapPhat, MaDonVi;
GO
