/*8 VIEWS */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE QuanLyQuanTrang;
GO

-- 1. vw_CapPhatCaNhan: Khôi phục MaKichCo thực nhận qua phép nối theo Phương án A (mục 3.4.1)
CREATE OR ALTER VIEW dbo.vw_CapPhatCaNhan
AS
SELECT
    c.MaCapPhat,
    c.MaPhieuXuat,
    c.MaQuanTrang,
    c.MaQuanNhan,
    p.MaKichCo,
    c.SoLuong,
    c.NgayNhan,
    c.HanSuDung,
    c.TrangThaiSuDung
FROM dbo.CapPhatCaNhan AS c
INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan AS p
    ON p.MaPhieuXuat = c.MaPhieuXuat
   AND p.MaQuanTrang = c.MaQuanTrang
   AND p.MaQuanNhan  = c.MaQuanNhan;
GO

-- 2. vw_TonKhoHienHanh: Tồn kho hiện hành theo kho - quân trang - kích cỡ
CREATE OR ALTER VIEW dbo.vw_TonKhoHienHanh
AS
SELECT
    tk.MaKho,
    k.TenKho,
    tk.MaQuanTrang,
    qt.TenQuanTrang,
    qt.ChungLoai,
    qt.DonViTinh,
    tk.MaKichCo,
    kc.TenKichCo,
    kc.NhomKichCo,
    tk.SoLuong
FROM dbo.TonKho tk
INNER JOIN dbo.KhoHang k ON k.MaKho = tk.MaKho
INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = tk.MaQuanTrang
INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = tk.MaKichCo;
GO

-- 3. vw_NhapXuatTon: Đối chiếu Nhập đã xác nhận - Xuất đã xuất kho và TonKho hiện hành
CREATE OR ALTER VIEW dbo.vw_NhapXuatTon
AS
WITH Nhap AS (
    SELECT pn.MaKho, ct.MaQuanTrang, ct.MaKichCo, SUM(ct.SoLuong) AS TongNhap
    FROM dbo.PhieuNhapKho pn
    INNER JOIN dbo.ChiTietPhieuNhap ct ON ct.MaPhieuNhap = pn.MaPhieuNhap
    WHERE pn.TrangThai = N'Đã xác nhận'
    GROUP BY pn.MaKho, ct.MaQuanTrang, ct.MaKichCo
),
Xuat AS (
    SELECT px.MaKho, pb.MaQuanTrang, pb.MaKichCo, SUM(pb.SoLuong) AS TongXuat
    FROM dbo.PhieuXuatKho px
    INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb ON pb.MaPhieuXuat = px.MaPhieuXuat
    WHERE px.TrangThai = N'Đã xuất kho'
    GROUP BY px.MaKho, pb.MaQuanTrang, pb.MaKichCo
),
ToHop AS (
    SELECT MaKho, MaQuanTrang, MaKichCo FROM dbo.TonKho
    UNION
    SELECT MaKho, MaQuanTrang, MaKichCo FROM Nhap
    UNION
    SELECT MaKho, MaQuanTrang, MaKichCo FROM Xuat
)
SELECT
    th.MaKho,
    k.TenKho,
    th.MaQuanTrang,
    qt.TenQuanTrang,
    qt.ChungLoai,
    qt.DonViTinh,
    th.MaKichCo,
    kc.TenKichCo,
    ISNULL(n.TongNhap, 0) AS TongNhap,
    ISNULL(x.TongXuat, 0) AS TongXuat,
    ISNULL(n.TongNhap, 0) - ISNULL(x.TongXuat, 0) AS TonTinhToan,
    ISNULL(tk.SoLuong, 0) AS TonHienHanh,
    ISNULL(tk.SoLuong, 0) - (ISNULL(n.TongNhap, 0) - ISNULL(x.TongXuat, 0)) AS SaiLechDoiChieu
FROM ToHop th
INNER JOIN dbo.KhoHang k ON k.MaKho = th.MaKho
INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = th.MaQuanTrang
INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = th.MaKichCo
LEFT JOIN Nhap n ON n.MaKho = th.MaKho AND n.MaQuanTrang = th.MaQuanTrang AND n.MaKichCo = th.MaKichCo
LEFT JOIN Xuat x ON x.MaKho = th.MaKho AND x.MaQuanTrang = th.MaQuanTrang AND x.MaKichCo = th.MaKichCo
LEFT JOIN dbo.TonKho tk ON tk.MaKho = th.MaKho AND tk.MaQuanTrang = th.MaQuanTrang AND tk.MaKichCo = th.MaKichCo;
GO

-- 4. vw_LichSuCapPhatCaNhan: Lịch sử thực nhận đầy đủ thông tin đơn vị, đợt, kích cỡ, hạn dùng
CREATE OR ALTER VIEW dbo.vw_LichSuCapPhatCaNhan
AS
SELECT
    cp.MaCapPhat,
    cp.NgayNhan,
    cp.HanSuDung,
    cp.TrangThaiSuDung,
    cp.MaQuanNhan,
    qn.HoTen AS TenQuanNhan,
    qn.CapBac,
    qn.ChucVu,
    qn.DoiTuong,
    dv.MaDonVi,
    dv.TenDonVi,
    cp.MaPhieuXuat,
    px.LoaiXuat,
    px.NgayXuat,
    px.MaDotCapPhat,
    ISNULL(dcp.TenDot, N'Cấp phát ngoài đợt') AS TenDot,
    cp.MaQuanTrang,
    qt.TenQuanTrang,
    qt.ChungLoai,
    qt.DonViTinh,
    cp.MaKichCo,
    kc.TenKichCo,
    cp.SoLuong AS SoLuongThucNhan
FROM dbo.vw_CapPhatCaNhan cp
INNER JOIN dbo.PhieuXuatKho px ON px.MaPhieuXuat = cp.MaPhieuXuat
INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = cp.MaQuanNhan
INNER JOIN dbo.DonVi dv ON dv.MaDonVi = qn.MaDonVi
INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = cp.MaQuanTrang
INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = cp.MaKichCo
LEFT JOIN dbo.DotCapPhat dcp ON dcp.MaDotCapPhat = px.MaDotCapPhat;
GO

-- 5. vw_TongHopDotCapPhat: Đối chiếu Chốt nhu cầu - Đề nghị - Phân bổ - Xuất kho - Thực nhận
CREATE OR ALTER VIEW dbo.vw_TongHopDotCapPhat
AS
SELECT
    dcp.MaDotCapPhat,
    dcp.TenDot,
    dcp.LoaiDot,
    dcp.TrangThai AS TrangThaiDot,
    dcp.HanTongHop,
    dcp.NgayHenCapPhat,
    dq.MaQuanTrang,
    qt.TenQuanTrang,
    qt.DonViTinh,
    dq.SoLuongNhuCauChot,
    ISNULL(dn.TongDeNghi, 0) AS TongDeNghi,
    ISNULL(pb.TongDaPhanBo, 0) AS TongDaPhanBo,
    ISNULL(pb.TongDaXuatKho, 0) AS TongDaXuatKho,
    ISNULL(tn.TongThucNhan, 0) AS TongThucNhan,
    ISNULL(pb.TongDaXuatKho, 0) - ISNULL(tn.TongThucNhan, 0) AS ConThieuChuaNhan
FROM dbo.DotCapPhat dcp
INNER JOIN dbo.DotCapPhat_QuanTrang dq ON dq.MaDotCapPhat = dcp.MaDotCapPhat
INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = dq.MaQuanTrang
OUTER APPLY (
    SELECT SUM(ct.SoLuong) AS TongDeNghi
    FROM dbo.BaoCaoCapPhatDonVi bc
    INNER JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
    WHERE bc.MaDotCapPhat = dcp.MaDotCapPhat
      AND bc.TrangThai <> N'Đã hủy'
      AND ct.MaQuanTrang = dq.MaQuanTrang
) dn
OUTER APPLY (
    SELECT
        SUM(pb.SoLuong) AS TongDaPhanBo,
        SUM(CASE WHEN px.TrangThai = N'Đã xuất kho' THEN pb.SoLuong ELSE 0 END) AS TongDaXuatKho
    FROM dbo.PhieuXuatKho px
    INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb ON pb.MaPhieuXuat = px.MaPhieuXuat
    WHERE px.MaDotCapPhat = dcp.MaDotCapPhat
      AND px.TrangThai <> N'Đã hủy'
      AND pb.MaQuanTrang = dq.MaQuanTrang
) pb
OUTER APPLY (
    SELECT SUM(cp.SoLuong) AS TongThucNhan
    FROM dbo.PhieuXuatKho px
    INNER JOIN dbo.CapPhatCaNhan cp ON cp.MaPhieuXuat = px.MaPhieuXuat
    WHERE px.MaDotCapPhat = dcp.MaDotCapPhat
      AND px.TrangThai = N'Đã xuất kho'
      AND cp.MaQuanTrang = dq.MaQuanTrang
) tn;
GO

-- 6. vw_DoiChieuTieuChuan: Đối chiếu tiêu chuẩn của quân nhân đang công tác
CREATE OR ALTER VIEW dbo.vw_DoiChieuTieuChuan
AS
SELECT
    qn.MaQuanNhan,
    qn.HoTen,
    qn.CapBac,
    dv.MaDonVi,
    dv.TenDonVi,
    qn.DoiTuong,
    tc.MaTieuChuan,
    tc.MaQuanTrang,
    qt.TenQuanTrang,
    qt.DonViTinh,
    tc.SoLuongDinhMuc,
    tc.NienHan AS NienHanThang,
    ISNULL(ls.DaNhanConHieuLuc, 0) AS DaNhanConHieuLuc,
    CASE
        WHEN tc.SoLuongDinhMuc - ISNULL(ls.DaNhanConHieuLuc, 0) > 0
            THEN tc.SoLuongDinhMuc - ISNULL(ls.DaNhanConHieuLuc, 0)
        ELSE 0
    END AS ConDuocCap
FROM dbo.QuanNhan qn
INNER JOIN dbo.DonVi dv ON dv.MaDonVi = qn.MaDonVi
INNER JOIN dbo.TieuChuanCapPhat tc ON tc.DoiTuong = qn.DoiTuong
INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = tc.MaQuanTrang
OUTER APPLY (
    SELECT SUM(cp.SoLuong) AS DaNhanConHieuLuc
    FROM dbo.CapPhatCaNhan cp
    WHERE cp.MaQuanNhan = qn.MaQuanNhan
      AND cp.MaQuanTrang = tc.MaQuanTrang
      AND cp.TrangThaiSuDung IN (N'Đang sử dụng', N'Hư hỏng')
      AND cp.HanSuDung > CAST(SYSDATETIME() AS DATE)
) ls
WHERE qn.TrangThai = N'Đang công tác'
  AND qt.TrangThai = N'Đang sử dụng';
GO

-- 7. vw_BaoCaoNhuCauDonVi: Theo dõi tiến độ gửi báo cáo của từng đại đội trong đợt
CREATE OR ALTER VIEW dbo.vw_BaoCaoNhuCauDonVi
AS
SELECT
    dcp.MaDotCapPhat,
    dcp.TenDot,
    dcp.HanTongHop,
    ddv.MaDonVi,
    dv.TenDonVi,
    bc.MaBaoCao,
    ISNULL(bc.TrangThai, N'Chưa lập báo cáo') AS TrangThaiBaoCao,
    bc.NguoiGui,
    nd.HoTen AS TenNguoiGui,
    bc.NgayGui,
    CASE
        WHEN bc.NgayGui IS NULL AND CAST(SYSDATETIME() AS DATE) > dcp.HanTongHop THEN N'Quá hạn chưa gửi'
        WHEN bc.NgayGui IS NULL THEN N'Chưa gửi'
        WHEN CAST(bc.NgayGui AS DATE) <= dcp.HanTongHop THEN N'Đúng hạn'
        ELSE N'Trễ hạn'
    END AS TinhTrangHanNop,
    COUNT(ct.MaQuanNhan) AS SoDongDeNghi,
    ISNULL(SUM(ct.SoLuong), 0) AS TongSoLuongDeNghi
FROM dbo.DotCapPhat dcp
INNER JOIN dbo.DotCapPhat_DonVi ddv ON ddv.MaDotCapPhat = dcp.MaDotCapPhat
INNER JOIN dbo.DonVi dv ON dv.MaDonVi = ddv.MaDonVi
LEFT JOIN dbo.BaoCaoCapPhatDonVi bc
    ON bc.MaDotCapPhat = ddv.MaDotCapPhat AND bc.MaDonVi = ddv.MaDonVi
LEFT JOIN dbo.NguoiDung nd ON nd.MaNguoiDung = bc.NguoiGui
LEFT JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
GROUP BY
    dcp.MaDotCapPhat, dcp.TenDot, dcp.HanTongHop,
    ddv.MaDonVi, dv.TenDonVi, bc.MaBaoCao, bc.TrangThai,
    bc.NguoiGui, nd.HoTen, bc.NgayGui;
GO

-- 8. vw_TheoDoiPhanBoVaThucNhan: Đối chiếu số lượng xuất, phân bổ và thực nhận
CREATE OR ALTER VIEW dbo.vw_TheoDoiPhanBoVaThucNhan
AS
SELECT
    px.MaPhieuXuat,
    px.TrangThai AS TrangThaiPhieuXuat,
    px.LoaiXuat,
    px.MaDotCapPhat,
    pb.MaQuanTrang,
    qt.TenQuanTrang,
    pb.MaQuanNhan,
    qn.HoTen,
    qn.MaDonVi,
    pb.MaKichCo,
    kc.TenKichCo,
    ct.SoLuong AS SoLuongDongPhieuXuat,
    pb.SoLuong AS SoLuongPhanBo,
    ISNULL(SUM(cp.SoLuong), 0) AS SoLuongThucNhan,
    pb.SoLuong - ISNULL(SUM(cp.SoLuong), 0) AS SoLuongConThieu
FROM dbo.PhieuXuatKho px
INNER JOIN dbo.ChiTietPhieuXuat ct ON ct.MaPhieuXuat = px.MaPhieuXuat
INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb
    ON pb.MaPhieuXuat = ct.MaPhieuXuat AND pb.MaQuanTrang = ct.MaQuanTrang
INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = pb.MaQuanTrang
INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = pb.MaQuanNhan
INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = pb.MaKichCo
LEFT JOIN dbo.CapPhatCaNhan cp
    ON cp.MaPhieuXuat = pb.MaPhieuXuat
   AND cp.MaQuanTrang = pb.MaQuanTrang
   AND cp.MaQuanNhan  = pb.MaQuanNhan
GROUP BY
    px.MaPhieuXuat, px.TrangThai, px.LoaiXuat, px.MaDotCapPhat,
    pb.MaQuanTrang, qt.TenQuanTrang, pb.MaQuanNhan, qn.HoTen,
    qn.MaDonVi, pb.MaKichCo, kc.TenKichCo, ct.SoLuong, pb.SoLuong;
GO

PRINT N'[OK] Đã tạo thành công 8 Views tra cứu, đối chiếu và báo cáo.';
GO
