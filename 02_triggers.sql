
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE QuanLyQuanTrang;
GO

/* 1. DonVi: Chống chu trình cây đơn vị, giới hạn tối đa 01 Tiểu đoàn & kiểm tra cấp đơn vị cha */
CREATE OR ALTER TRIGGER dbo.TR_DonVi_ChongChuTrinhVaCapBac
ON dbo.DonVi
AFTER INSERT, UPDATE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF (SELECT COUNT(*) FROM dbo.DonVi WHERE CapDonVi = N'Tiểu đoàn') > 1
        THROW 50001, N'Vi phạm phạm vi đề tài: Hệ thống chỉ quản lý tối đa 01 đơn vị cấp Tiểu đoàn.', 1;

    IF EXISTS (
        SELECT 1
        FROM dbo.DonVi dv
        INNER JOIN dbo.DonVi cha ON cha.MaDonVi = dv.MaDonViCha
        WHERE dv.CapDonVi = N'Đại đội'
          AND cha.CapDonVi <> N'Tiểu đoàn'
    )
        THROW 50002, N'Đơn vị cha của Đại đội phải là đơn vị cấp Tiểu đoàn.', 1;

    IF EXISTS (
        SELECT 1
        FROM dbo.DonVi cha
        WHERE cha.CapDonVi = N'Đại đội'
          AND EXISTS (SELECT 1 FROM dbo.DonVi con WHERE con.MaDonViCha = cha.MaDonVi)
    )
        THROW 50003, N'Không thể chuyển đơn vị đang có đại đội trực thuộc thành cấp Đại đội.', 1;

    DECLARE @HasCycle BIT = 0;

    ;WITH Cay AS (
        SELECT MaDonVi AS StartNode, MaDonViCha AS CurrentParent, 1 AS Depth
        FROM inserted
        WHERE MaDonViCha IS NOT NULL
        UNION ALL
        SELECT c.StartNode, dv.MaDonViCha, c.Depth + 1
        FROM Cay c
        INNER JOIN dbo.DonVi dv ON dv.MaDonVi = c.CurrentParent
        WHERE dv.MaDonViCha IS NOT NULL
          AND c.CurrentParent <> c.StartNode
          AND c.Depth < 20
    )
    SELECT TOP 1 @HasCycle = 1
    FROM Cay
    WHERE CurrentParent = StartNode OR Depth >= 20;

    IF @HasCycle = 1
        THROW 50004, N'Phát hiện chu trình phân cấp trong bảng DonVi.', 1;
END;
GO

/* 2. QuanNhan: Quân nhân phải thuộc một đơn vị cấp Đại đội */
CREATE OR ALTER TRIGGER dbo.TR_QuanNhan_KiemTraDonVi
ON dbo.QuanNhan
AFTER INSERT, UPDATE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DonVi dv ON dv.MaDonVi = i.MaDonVi
        WHERE dv.CapDonVi <> N'Đại đội'
    )
        THROW 50005, N'Mỗi quân nhân phải thuộc một đơn vị cấp Đại đội hợp lệ.', 1;
END;
GO

/* 3. KhoHang: Phạm vi đề tài chỉ quản lý tối đa 01 kho quân trang */
CREATE OR ALTER TRIGGER dbo.TR_KhoHang_MotKhoDuyNhat
ON dbo.KhoHang
AFTER INSERT, UPDATE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF (SELECT COUNT(*) FROM dbo.KhoHang) > 1
        THROW 50006, N'Vi phạm phạm vi đề tài: Hệ thống chỉ quản lý tối đa 01 kho quân trang.', 1;
END;
GO

/* 4. DM_KichCo: Bảo vệ mã kích cỡ quy ước KC_KAD (Không áp dụng) */
CREATE OR ALTER TRIGGER dbo.TR_DM_KichCo_BaoVeMaQuyUoc
ON dbo.DM_KichCo
AFTER UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        LEFT JOIN inserted i ON i.MaKichCo = d.MaKichCo
        WHERE d.MaKichCo = 'KC_KAD'
          AND (i.MaKichCo IS NULL OR i.NhomKichCo <> N'Không áp dụng')
    )
        THROW 50007, N'Không được xóa hoặc thay đổi nhóm của mã kích cỡ quy ước KC_KAD (Không áp dụng).', 1;
END;
GO

/* 5. ThongSoQuanNhan: Kiểm tra mặt hàng đang sử dụng, quy ước KC_KAD và nhóm kích cỡ phù hợp */
CREATE OR ALTER TRIGGER dbo.TR_ThongSoQuanNhan_KiemTraKichCo
ON dbo.ThongSoQuanNhan
AFTER INSERT, UPDATE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        WHERE qt.TrangThai <> N'Đang sử dụng'
    )
        THROW 50008, N'Mặt hàng quân trang đã ngừng sử dụng, không thể cập nhật thông số kích cỡ.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        WHERE (qt.CoKichCo = 0 AND i.MaKichCo <> 'KC_KAD')
           OR (qt.CoKichCo = 1 AND i.MaKichCo = 'KC_KAD')
    )
        THROW 50009, N'Vi phạm quy ước kích cỡ trên ThongSoQuanNhan (CoKichCo không khớp KC_KAD).', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = i.MaKichCo
        WHERE qt.CoKichCo = 1
          AND (
              (qt.ChungLoai = N'Quân phục' AND kc.NhomKichCo <> N'Quần áo')
              OR (qt.ChungLoai = N'Giày dép' AND kc.NhomKichCo <> N'Giày dép')
              OR (qt.ChungLoai = N'Mũ nón' AND kc.NhomKichCo <> N'Mũ nón')
          )
    )
        THROW 50010, N'Nhóm kích cỡ trong ThongSoQuanNhan không phù hợp với chủng loại quân trang.', 1;
END;
GO

/* 6. PhieuNhapKho: Bảo vệ vòng đời phiếu nhập & khóa lịch sử sau xác nhận */
CREATE OR ALTER TRIGGER dbo.TR_PhieuNhapKho_BaoVeNghiepVu
ON dbo.PhieuNhapKho
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    DECLARE @AllowTransition BIT = TRY_CAST(SESSION_CONTEXT(N'QLQT_AllowDocTransition') AS BIT);

    IF EXISTS (
        SELECT 1
        FROM deleted d
        LEFT JOIN inserted i ON i.MaPhieuNhap = d.MaPhieuNhap
        WHERE i.MaPhieuNhap IS NULL
          AND d.TrangThai = N'Đã xác nhận'
    )
        THROW 50011, N'Không được xóa cứng phiếu nhập kho đã xác nhận hoàn tất.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN deleted d ON d.MaPhieuNhap = i.MaPhieuNhap
        WHERE d.MaPhieuNhap IS NULL
          AND i.TrangThai <> N'Nháp'
    )
        THROW 50012, N'Phiếu nhập kho mới lập phải ở trạng thái Nháp; sau đó gọi sp_XacNhanPhieuNhap.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.MaPhieuNhap = d.MaPhieuNhap
        WHERE d.TrangThai IN (N'Đã xác nhận', N'Đã hủy')
    )
        THROW 50013, N'Không được chỉnh sửa phiếu nhập kho đã xác nhận hoặc đã hủy.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.MaPhieuNhap = d.MaPhieuNhap
        WHERE d.TrangThai <> i.TrangThai
          AND ISNULL(@AllowTransition, 0) <> 1
    )
        THROW 50014, N'Không được đổi trạng thái phiếu nhập trực tiếp; hãy gọi sp_XacNhanPhieuNhap hoặc sp_HuyPhieuNhap.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.NguoiDung nd ON nd.MaNguoiDung = i.NguoiLap
        WHERE i.TrangThai = N'Nháp'
          AND nd.TrangThai <> N'Đang hoạt động'
    )
        THROW 50015, N'Tài khoản người lập phiếu nhập đang ở trạng thái ngừng sử dụng.', 1;
END;
GO

/* 7. ChiTietPhieuNhap: Chỉ sửa khi phiếu Nháp & khớp quy ước kích cỡ */
CREATE OR ALTER TRIGGER dbo.TR_ChiTietPhieuNhap_KiemTra
ON dbo.ChiTietPhieuNhap
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT MaPhieuNhap FROM inserted UNION SELECT MaPhieuNhap FROM deleted) x
        INNER JOIN dbo.PhieuNhapKho pn ON pn.MaPhieuNhap = x.MaPhieuNhap
        WHERE pn.TrangThai <> N'Nháp'
    )
        THROW 50020, N'Chỉ được thêm, sửa hoặc xóa chi tiết phiếu nhập khi phiếu ở trạng thái Nháp.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        WHERE qt.TrangThai <> N'Đang sử dụng'
    )
        THROW 50021, N'Mặt hàng quân trang trong chi tiết phiếu nhập đang ngừng sử dụng.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        WHERE (qt.CoKichCo = 0 AND i.MaKichCo <> 'KC_KAD')
           OR (qt.CoKichCo = 1 AND i.MaKichCo = 'KC_KAD')
    )
        THROW 50022, N'Vi phạm quy ước kích cỡ trên ChiTietPhieuNhap (CoKichCo không khớp KC_KAD).', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = i.MaKichCo
        WHERE qt.CoKichCo = 1
          AND (
              (qt.ChungLoai = N'Quân phục' AND kc.NhomKichCo <> N'Quần áo')
              OR (qt.ChungLoai = N'Giày dép' AND kc.NhomKichCo <> N'Giày dép')
              OR (qt.ChungLoai = N'Mũ nón' AND kc.NhomKichCo <> N'Mũ nón')
          )
    )
        THROW 50023, N'Nhóm kích cỡ trên ChiTietPhieuNhap không phù hợp với chủng loại quân trang.', 1;
END;
GO

/* 8. DotCapPhat_DonVi: Chỉ đại đội được tham gia đợt chưa đóng/hủy */
CREATE OR ALTER TRIGGER dbo.TR_DotCapPhat_DonVi_KiemTra
ON dbo.DotCapPhat_DonVi
AFTER INSERT, UPDATE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DonVi dv ON dv.MaDonVi = i.MaDonVi
        WHERE dv.CapDonVi <> N'Đại đội'
    )
        THROW 50025, N'Chỉ các đơn vị cấp Đại đội mới được đăng ký tham gia đợt cấp phát.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DotCapPhat d ON d.MaDotCapPhat = i.MaDotCapPhat
        WHERE d.TrangThai IN (N'Đã đóng', N'Đã hủy')
    )
        THROW 50026, N'Không thể thêm hoặc sửa đơn vị tham gia cho đợt cấp phát đã đóng hoặc đã hủy.', 1;
END;
GO

/* 9. DotCapPhat_QuanTrang: Mặt hàng đang sử dụng & bảo vệ SoLuongNhuCauChot */
CREATE OR ALTER TRIGGER dbo.TR_DotCapPhat_QuanTrang_BaoVeChot
ON dbo.DotCapPhat_QuanTrang
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    DECLARE @AllowChot BIT = TRY_CAST(SESSION_CONTEXT(N'QLQT_AllowChotNhuCau') AS BIT);

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        WHERE qt.TrangThai <> N'Đang sử dụng'
    )
        THROW 50027, N'Không thể đưa mặt hàng ngừng sử dụng vào đợt cấp phát.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN deleted d ON d.MaDotCapPhat = i.MaDotCapPhat AND d.MaQuanTrang = i.MaQuanTrang
        WHERE (
            (d.MaDotCapPhat IS NULL AND i.SoLuongNhuCauChot IS NOT NULL)
            OR (d.MaDotCapPhat IS NOT NULL AND ISNULL(d.SoLuongNhuCauChot, -1) <> ISNULL(i.SoLuongNhuCauChot, -1))
        )
          AND ISNULL(@AllowChot, 0) <> 1
    )
        THROW 50028, N'Không được nhập hoặc sửa trực tiếp SoLuongNhuCauChot; hãy gọi sp_ChotNhuCauDotCapPhat.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        LEFT JOIN inserted i ON i.MaDotCapPhat = d.MaDotCapPhat AND i.MaQuanTrang = d.MaQuanTrang
        WHERE i.MaDotCapPhat IS NULL
          AND d.SoLuongNhuCauChot IS NOT NULL
          AND ISNULL(@AllowChot, 0) <> 1
    )
        THROW 50029, N'Không được xóa mặt hàng đã chốt nhu cầu khỏi đợt cấp phát.', 1;
END;
GO

/* 10. BaoCaoCapPhatDonVi: Bảo vệ luồng trạng thái, khóa báo cáo đã chốt & kiểm tra người gửi */
CREATE OR ALTER TRIGGER dbo.TR_BaoCaoCapPhatDonVi_BaoVeNghiepVu
ON dbo.BaoCaoCapPhatDonVi
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    DECLARE @AllowTransition BIT = TRY_CAST(SESSION_CONTEXT(N'QLQT_AllowDocTransition') AS BIT);

    IF EXISTS (
        SELECT 1
        FROM deleted d
        LEFT JOIN inserted i ON i.MaBaoCao = d.MaBaoCao
        WHERE i.MaBaoCao IS NULL
          AND d.TrangThai IN (N'Đã chốt', N'Đã gộp vào phiếu')
    )
        THROW 50030, N'Không được xóa báo cáo nhu cầu đã chốt hoặc đã gộp vào phiếu xuất.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN deleted d ON d.MaBaoCao = i.MaBaoCao
        WHERE d.MaBaoCao IS NULL
          AND i.TrangThai <> N'Đang lập'
    )
        THROW 50031, N'Báo cáo cấp phát đơn vị mới lập phải ở trạng thái Đang lập.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.MaBaoCao = d.MaBaoCao
        WHERE d.TrangThai IN (N'Đã gộp vào phiếu', N'Đã hủy')
    )
        THROW 50032, N'Không được chỉnh sửa báo cáo đã gộp vào phiếu xuất hoặc đã hủy.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.MaBaoCao = d.MaBaoCao
        WHERE (d.TrangThai <> i.TrangThai
               OR d.TrangThai IN (N'Đã gửi', N'Đã chốt'))
          AND ISNULL(@AllowTransition, 0) <> 1
    )
        THROW 50033, N'Không được sửa trực tiếp báo cáo đã gửi/đã chốt hoặc đổi trạng thái ngoài Stored Procedure.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.NguoiDung nd ON nd.MaNguoiDung = i.NguoiGui
        WHERE i.NguoiGui IS NOT NULL
          AND (
              nd.TrangThai <> N'Đang hoạt động'
              OR (nd.MaVaiTro = 'VT_CBDD' AND nd.MaDonVi <> i.MaDonVi)
          )
    )
        THROW 50034, N'Người gửi báo cáo không hoạt động hoặc cán bộ đại đội gửi hộ đơn vị khác.', 1;
END;
GO

/* 11. ChiTietBaoCaoCapPhat: Báo cáo Đang lập/Yêu cầu sửa, quân nhân đúng đại đội, mặt hàng thuộc đợt */
CREATE OR ALTER TRIGGER dbo.TR_ChiTietBaoCaoCapPhat_KiemTra
ON dbo.ChiTietBaoCaoCapPhat
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT MaBaoCao FROM inserted UNION SELECT MaBaoCao FROM deleted) x
        INNER JOIN dbo.BaoCaoCapPhatDonVi bc ON bc.MaBaoCao = x.MaBaoCao
        WHERE bc.TrangThai NOT IN (N'Đang lập', N'Yêu cầu sửa')
    )
        THROW 50035, N'Chỉ được sửa chi tiết báo cáo khi báo cáo ở trạng thái Đang lập hoặc Yêu cầu sửa.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.BaoCaoCapPhatDonVi bc ON bc.MaBaoCao = i.MaBaoCao
        INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = i.MaQuanNhan
        WHERE qn.TrangThai <> N'Đang công tác'
           OR qn.MaDonVi <> bc.MaDonVi
    )
        THROW 50036, N'Quân nhân trong chi tiết báo cáo phải đang công tác và thuộc đúng đại đội lập báo cáo.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.BaoCaoCapPhatDonVi bc ON bc.MaBaoCao = i.MaBaoCao
        LEFT JOIN dbo.DotCapPhat_QuanTrang dq
            ON dq.MaDotCapPhat = bc.MaDotCapPhat AND dq.MaQuanTrang = i.MaQuanTrang
        WHERE dq.MaQuanTrang IS NULL
    )
        THROW 50037, N'Mặt hàng đề nghị không nằm trong danh sách mặt hàng của đợt cấp phát.', 1;
END;
GO

/* 12. PhieuXuatKho: Bảo vệ quy trình Nháp -> Chờ duyệt -> Đã duyệt -> Đã xuất kho */
CREATE OR ALTER TRIGGER dbo.TR_PhieuXuatKho_BaoVeNghiepVu
ON dbo.PhieuXuatKho
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    DECLARE @AllowTransition BIT = TRY_CAST(SESSION_CONTEXT(N'QLQT_AllowDocTransition') AS BIT);

    IF EXISTS (
        SELECT 1
        FROM deleted d
        LEFT JOIN inserted i ON i.MaPhieuXuat = d.MaPhieuXuat
        WHERE i.MaPhieuXuat IS NULL
          AND d.TrangThai IN (N'Đã duyệt', N'Đã xuất kho')
    )
        THROW 50040, N'Không được xóa phiếu xuất đã phê duyệt hoặc đã xuất kho.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN deleted d ON d.MaPhieuXuat = i.MaPhieuXuat
        WHERE d.MaPhieuXuat IS NULL
          AND i.TrangThai <> N'Nháp'
    )
        THROW 50041, N'Phiếu xuất kho mới lập phải ở trạng thái Nháp.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.MaPhieuXuat = d.MaPhieuXuat
        WHERE d.TrangThai IN (N'Đã xuất kho', N'Đã hủy')
    )
        THROW 50042, N'Không được chỉnh sửa phiếu xuất đã xuất kho hoặc đã hủy.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.MaPhieuXuat = d.MaPhieuXuat
        WHERE (
            d.TrangThai <> i.TrangThai
            OR d.TrangThai IN (N'Chờ duyệt', N'Đã duyệt')
            OR ISNULL(d.NguoiDuyet, '') <> ISNULL(i.NguoiDuyet, '')
            OR ISNULL(d.NguoiXuat, '') <> ISNULL(i.NguoiXuat, '')
        )
          AND ISNULL(@AllowTransition, 0) <> 1
    )
        THROW 50043, N'Không được đổi trạng thái hoặc sửa phiếu đã gửi duyệt/đã duyệt trực tiếp ngoài Stored Procedure.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.NguoiDung nd ON nd.MaNguoiDung = i.NguoiLap
        WHERE i.TrangThai = N'Nháp'
          AND nd.TrangThai <> N'Đang hoạt động'
    )
        THROW 50044, N'Tài khoản người lập phiếu xuất đang ngừng sử dụng.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DotCapPhat dcp ON dcp.MaDotCapPhat = i.MaDotCapPhat
        WHERE i.TrangThai = N'Nháp'
          AND (dcp.MaKho <> i.MaKho OR dcp.TrangThai IN (N'Đã đóng', N'Đã hủy'))
    )
        THROW 50045, N'Đợt cấp phát liên kết với phiếu xuất phải cùng kho và chưa đóng/chưa hủy.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DonVi dv ON dv.MaDonVi = i.MaDonViNhan
        WHERE i.MaDonViNhan IS NOT NULL
          AND dv.CapDonVi <> N'Đại đội'
    )
        THROW 50046, N'Đơn vị nhận trên phiếu xuất (nếu chỉ định) phải là cấp Đại đội.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN dbo.DotCapPhat_DonVi ddv
            ON ddv.MaDotCapPhat = i.MaDotCapPhat AND ddv.MaDonVi = i.MaDonViNhan
        WHERE i.MaDotCapPhat IS NOT NULL
          AND i.MaDonViNhan IS NOT NULL
          AND ddv.MaDonVi IS NULL
    )
        THROW 50047, N'Đơn vị nhận được chỉ định trên phiếu xuất không tham gia đợt cấp phát này.', 1;
END;
GO

/* 13. ChiTietPhieuXuat: Chỉ sửa khi phiếu Nháp, kiểm tra mặt hàng thuộc đợt & không nhỏ hơn phân bổ */
CREATE OR ALTER TRIGGER dbo.TR_ChiTietPhieuXuat_KiemTra
ON dbo.ChiTietPhieuXuat
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT MaPhieuXuat FROM inserted UNION SELECT MaPhieuXuat FROM deleted) x
        INNER JOIN dbo.PhieuXuatKho px ON px.MaPhieuXuat = x.MaPhieuXuat
        WHERE px.TrangThai <> N'Nháp'
    )
        THROW 50050, N'Chỉ được thêm, sửa hoặc xóa ChiTietPhieuXuat khi phiếu ở trạng thái Nháp.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        WHERE qt.TrangThai <> N'Đang sử dụng'
    )
        THROW 50051, N'Mặt hàng quân trang trong chi tiết phiếu xuất đang ngừng sử dụng.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.PhieuXuatKho px ON px.MaPhieuXuat = i.MaPhieuXuat
        LEFT JOIN dbo.DotCapPhat_QuanTrang dq
            ON dq.MaDotCapPhat = px.MaDotCapPhat AND dq.MaQuanTrang = i.MaQuanTrang
        WHERE px.LoaiXuat = N'Theo đợt'
          AND dq.MaQuanTrang IS NULL
    )
        THROW 50052, N'Phiếu xuất theo đợt chỉ được xuất các mặt hàng thuộc danh sách của đợt.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN (
            SELECT MaPhieuXuat, MaQuanTrang, SUM(SoLuong) AS TongPhanBo
            FROM dbo.ChiTietPhieuXuat_QuanNhan
            GROUP BY MaPhieuXuat, MaQuanTrang
        ) pb ON pb.MaPhieuXuat = i.MaPhieuXuat AND pb.MaQuanTrang = i.MaQuanTrang
        WHERE i.SoLuong < pb.TongPhanBo
    )
        THROW 50053, N'SoLuong trên ChiTietPhieuXuat không được nhỏ hơn tổng đã phân bổ ở ChiTietPhieuXuat_QuanNhan.', 1;
END;
GO

/* 14. ChiTietPhieuXuat_QuanNhan: Chỉ sửa khi Nháp, kiểm tra đơn vị/kích cỡ & tổng phân bổ */
CREATE OR ALTER TRIGGER dbo.TR_ChiTietPhieuXuat_QuanNhan_KiemTra
ON dbo.ChiTietPhieuXuat_QuanNhan
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT MaPhieuXuat FROM inserted UNION SELECT MaPhieuXuat FROM deleted) x
        INNER JOIN dbo.PhieuXuatKho px ON px.MaPhieuXuat = x.MaPhieuXuat
        WHERE px.TrangThai <> N'Nháp'
    )
        THROW 50055, N'Chỉ được thay đổi phân bổ quân nhân khi phiếu xuất ở trạng thái Nháp.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = i.MaQuanNhan
        INNER JOIN dbo.PhieuXuatKho px ON px.MaPhieuXuat = i.MaPhieuXuat
        WHERE qn.TrangThai <> N'Đang công tác'
           OR (px.MaDonViNhan IS NOT NULL AND qn.MaDonVi <> px.MaDonViNhan)
    )
        THROW 50056, N'Quân nhân được phân bổ phải đang công tác và thuộc đúng MaDonViNhan (nếu phiếu chỉ định đại đội).', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        WHERE (qt.CoKichCo = 0 AND i.MaKichCo <> 'KC_KAD')
           OR (qt.CoKichCo = 1 AND i.MaKichCo = 'KC_KAD')
    )
        THROW 50057, N'Vi phạm quy ước kích cỡ trên phân bổ ChiTietPhieuXuat_QuanNhan (CoKichCo không khớp KC_KAD).', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = i.MaKichCo
        WHERE qt.CoKichCo = 1
          AND (
              (qt.ChungLoai = N'Quân phục' AND kc.NhomKichCo <> N'Quần áo')
              OR (qt.ChungLoai = N'Giày dép' AND kc.NhomKichCo <> N'Giày dép')
              OR (qt.ChungLoai = N'Mũ nón' AND kc.NhomKichCo <> N'Mũ nón')
          )
    )
        THROW 50058, N'Nhóm kích cỡ phân bổ không phù hợp với chủng loại quân trang.', 1;

    IF EXISTS (
        SELECT 1
        FROM (SELECT DISTINCT MaPhieuXuat, MaQuanTrang FROM inserted) k
        INNER JOIN dbo.ChiTietPhieuXuat ct
            ON ct.MaPhieuXuat = k.MaPhieuXuat AND ct.MaQuanTrang = k.MaQuanTrang
        INNER JOIN (
            SELECT MaPhieuXuat, MaQuanTrang, SUM(SoLuong) AS TongPhanBo
            FROM dbo.ChiTietPhieuXuat_QuanNhan
            GROUP BY MaPhieuXuat, MaQuanTrang
        ) pb ON pb.MaPhieuXuat = k.MaPhieuXuat AND pb.MaQuanTrang = k.MaQuanTrang
        WHERE pb.TongPhanBo > ct.SoLuong
    )
        THROW 50059, N'Tổng phân bổ theo quân nhân vượt quá SoLuong trên ChiTietPhieuXuat.', 1;
END;
GO

/* 15. CapPhatCaNhan: Chỉ thực nhận khi phiếu Đã xuất kho, tổng nhận <= phân bổ,
       chặn xóa lịch sử và chỉ cho phép cập nhật TrangThaiSuDung */
CREATE OR ALTER TRIGGER dbo.TR_CapPhatCaNhan_KiemTra
ON dbo.CapPhatCaNhan
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        LEFT JOIN inserted i ON i.MaCapPhat = d.MaCapPhat
        WHERE i.MaCapPhat IS NULL
    )
        THROW 50060, N'Không được xóa lịch sử thực nhận trong bảng CapPhatCaNhan.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.MaCapPhat = d.MaCapPhat
        WHERE d.MaPhieuXuat <> i.MaPhieuXuat
           OR d.MaQuanTrang <> i.MaQuanTrang
           OR d.MaQuanNhan <> i.MaQuanNhan
           OR d.SoLuong <> i.SoLuong
           OR d.NgayNhan <> i.NgayNhan
           OR d.HanSuDung <> i.HanSuDung
    )
        THROW 50061, N'Chỉ được cập nhật TrangThaiSuDung trên CapPhatCaNhan; không được sửa số lượng, ngày nhận hoặc hạn sử dụng.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN deleted d ON d.MaCapPhat = i.MaCapPhat
        INNER JOIN dbo.PhieuXuatKho px ON px.MaPhieuXuat = i.MaPhieuXuat
        WHERE d.MaCapPhat IS NULL
          AND px.TrangThai <> N'Đã xuất kho'
    )
        THROW 50062, N'Chỉ được ghi nhận thực nhận vào CapPhatCaNhan sau khi phiếu xuất ở trạng thái Đã xuất kho.', 1;

    IF EXISTS (
        SELECT 1
        FROM (SELECT DISTINCT MaPhieuXuat, MaQuanTrang, MaQuanNhan FROM inserted) k
        INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb
            ON pb.MaPhieuXuat = k.MaPhieuXuat
           AND pb.MaQuanTrang = k.MaQuanTrang
           AND pb.MaQuanNhan = k.MaQuanNhan
        INNER JOIN (
            SELECT MaPhieuXuat, MaQuanTrang, MaQuanNhan, SUM(SoLuong) AS TongThucNhan
            FROM dbo.CapPhatCaNhan
            GROUP BY MaPhieuXuat, MaQuanTrang, MaQuanNhan
        ) cp
            ON cp.MaPhieuXuat = k.MaPhieuXuat
           AND cp.MaQuanTrang = k.MaQuanTrang
           AND cp.MaQuanNhan = k.MaQuanNhan
        WHERE cp.TongThucNhan > pb.SoLuong
    )
        THROW 50063, N'Tổng số lượng thực nhận vượt quá số lượng đã phân bổ trong ChiTietPhieuXuat_QuanNhan.', 1;
END;
GO

/* 16. TonKho: Bảo vệ cập nhật tồn kho chỉ qua giao dịch nghiệp vụ và đúng quy ước KC_KAD */
CREATE OR ALTER TRIGGER dbo.TR_TonKho_BaoVeNghiepVu
ON dbo.TonKho
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF @@ROWCOUNT = 0 RETURN;
    SET NOCOUNT ON;

    DECLARE @AllowTonKhoWrite BIT = TRY_CAST(SESSION_CONTEXT(N'QLQT_AllowTonKhoWrite') AS BIT);

    IF ISNULL(@AllowTonKhoWrite, 0) <> 1
        THROW 50070, N'Không được sửa trực tiếp bảng TonKho; tồn kho chỉ thay đổi qua sp_XacNhanPhieuNhap hoặc sp_XacNhanXuatKho.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = i.MaQuanTrang
        WHERE (qt.CoKichCo = 0 AND i.MaKichCo <> 'KC_KAD')
           OR (qt.CoKichCo = 1 AND i.MaKichCo = 'KC_KAD')
    )
        THROW 50071, N'Vi phạm quy ước kích cỡ trên bảng TonKho (CoKichCo không khớp KC_KAD).', 1;
END;
GO

PRINT N'[OK] Đã tạo thành công 16 triggers nghiệp vụ cho mô hình 22 bảng BCNF.';
GO
