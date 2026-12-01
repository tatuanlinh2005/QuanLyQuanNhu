/* 15 STORED PROCEDURES */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE QuanLyQuanTrang;
GO

/* 1. sp_TaoNguoiDung: Tạo tài khoản nghiệp vụ với SHA-256 salted hash */
CREATE OR ALTER PROCEDURE dbo.sp_TaoNguoiDung
    @MaNguoiDung   VARCHAR(20),
    @TenDangNhap   VARCHAR(50),
    @MatKhauPlain  NVARCHAR(100),
    @HoTen         NVARCHAR(100),
    @MaVaiTro      VARCHAR(20),
    @MaDonVi       VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @MatKhauPlain IS NULL OR LEN(@MatKhauPlain) < 6
        THROW 50101, N'Mật khẩu phải có tối thiểu 6 ký tự.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.VaiTro WHERE MaVaiTro = @MaVaiTro)
        THROW 50102, N'Vai trò người dùng không tồn tại.', 1;

    DECLARE @CapDonVi NVARCHAR(50) = (SELECT CapDonVi FROM dbo.DonVi WHERE MaDonVi = @MaDonVi);
    IF @CapDonVi IS NULL
        THROW 50103, N'Đơn vị phụ trách không tồn tại.', 1;

    IF @MaVaiTro = 'VT_CBDD' AND @CapDonVi <> N'Đại đội'
        THROW 50104, N'Tài khoản Cán bộ đại đội (VT_CBDD) phải gắn với một đơn vị cấp Đại đội.', 1;

    DECLARE @HashHex VARCHAR(64) = CONVERT(
        VARCHAR(64),
        HASHBYTES('SHA2_256', CAST(@TenDangNhap AS NVARCHAR(50)) + N'|QLQT_SALT_2026|' + @MatKhauPlain),
        2
    );

    INSERT INTO dbo.NguoiDung (MaNguoiDung, TenDangNhap, MatKhauHash, HoTen, MaVaiTro, MaDonVi)
    VALUES (@MaNguoiDung, @TenDangNhap, @HashHex, @HoTen, @MaVaiTro, @MaDonVi);
END;
GO

/* 2. sp_CapNhatThongSoQuanNhan: Cập nhật hoặc thêm mới kích cỡ hiện hành của quân nhân */
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatThongSoQuanNhan
    @MaQuanNhan   VARCHAR(20),
    @MaQuanTrang  VARCHAR(20),
    @MaKichCo     VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CoKichCo BIT;
    DECLARE @TrangThaiQT NVARCHAR(30);

    SELECT @CoKichCo = CoKichCo, @TrangThaiQT = TrangThai
    FROM dbo.DM_QuanTrang
    WHERE MaQuanTrang = @MaQuanTrang;

    IF @TrangThaiQT IS NULL
        THROW 50105, N'Không tìm thấy mặt hàng quân trang.', 1;

    IF @TrangThaiQT <> N'Đang sử dụng'
        THROW 50106, N'Mặt hàng quân trang đang ngừng sử dụng.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.QuanNhan WHERE MaQuanNhan = @MaQuanNhan AND TrangThai = N'Đang công tác')
        THROW 50107, N'Quân nhân không tồn tại hoặc không ở trạng thái Đang công tác.', 1;

    DECLARE @MaKichCoChuan VARCHAR(20) = CASE WHEN @CoKichCo = 0 THEN 'KC_KAD' ELSE @MaKichCo END;

    MERGE dbo.ThongSoQuanNhan AS dst
    USING (SELECT @MaQuanNhan AS MaQuanNhan, @MaQuanTrang AS MaQuanTrang, @MaKichCoChuan AS MaKichCo) AS src
    ON dst.MaQuanNhan = src.MaQuanNhan AND dst.MaQuanTrang = src.MaQuanTrang
    WHEN MATCHED THEN
        UPDATE SET dst.MaKichCo = src.MaKichCo
    WHEN NOT MATCHED BY TARGET THEN
        INSERT (MaQuanNhan, MaQuanTrang, MaKichCo)
        VALUES (src.MaQuanNhan, src.MaQuanTrang, src.MaKichCo);
END;
GO

/* 3. sp_XacNhanPhieuNhap: Xác nhận nhập kho và tăng TonKho đúng 01 lần (ACID) */
CREATE OR ALTER PROCEDURE dbo.sp_XacNhanPhieuNhap
    @MaPhieuNhap  VARCHAR(20),
    @NgayXacNhan  DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @MaKho VARCHAR(20);
    DECLARE @TrangThai NVARCHAR(30);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @MaKho = MaKho, @TrangThai = TrangThai
        FROM dbo.PhieuNhapKho WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuNhap = @MaPhieuNhap;

        IF @TrangThai IS NULL
            THROW 50110, N'Không tìm thấy phiếu nhập kho.', 1;

        IF @TrangThai <> N'Nháp'
            THROW 50111, N'Chỉ được xác nhận phiếu nhập kho ở trạng thái Nháp.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietPhieuNhap WHERE MaPhieuNhap = @MaPhieuNhap)
            THROW 50112, N'Phiếu nhập kho phải có ít nhất 01 dòng chi tiết trước khi xác nhận.', 1;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowTonKhoWrite', @value = 1;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        MERGE dbo.TonKho WITH (HOLDLOCK) AS dst
        USING (
            SELECT @MaKho AS MaKho, MaQuanTrang, MaKichCo, SoLuong
            FROM dbo.ChiTietPhieuNhap
            WHERE MaPhieuNhap = @MaPhieuNhap
        ) AS src
        ON dst.MaKho = src.MaKho AND dst.MaQuanTrang = src.MaQuanTrang AND dst.MaKichCo = src.MaKichCo
        WHEN MATCHED THEN
            UPDATE SET dst.SoLuong = dst.SoLuong + src.SoLuong
        WHEN NOT MATCHED BY TARGET THEN
            INSERT (MaKho, MaQuanTrang, MaKichCo, SoLuong)
            VALUES (src.MaKho, src.MaQuanTrang, src.MaKichCo, src.SoLuong);

        UPDATE dbo.PhieuNhapKho
        SET TrangThai = N'Đã xác nhận',
            NgayNhap = ISNULL(@NgayXacNhan, NgayNhap)
        WHERE MaPhieuNhap = @MaPhieuNhap;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowTonKhoWrite', @value = NULL;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowTonKhoWrite', @value = NULL;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 4. sp_HuyPhieuNhap: Hủy phiếu nhập ở trạng thái Nháp (không ảnh hưởng tồn kho) */
CREATE OR ALTER PROCEDURE dbo.sp_HuyPhieuNhap
    @MaPhieuNhap VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TrangThai NVARCHAR(30);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThai = TrangThai
        FROM dbo.PhieuNhapKho WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuNhap = @MaPhieuNhap;

        IF @TrangThai IS NULL
            THROW 50115, N'Không tìm thấy phiếu nhập kho.', 1;

        IF @TrangThai <> N'Nháp'
            THROW 50116, N'Chỉ được hủy phiếu nhập kho ở trạng thái Nháp.', 1;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        UPDATE dbo.PhieuNhapKho
        SET TrangThai = N'Đã hủy'
        WHERE MaPhieuNhap = @MaPhieuNhap;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 5. sp_GuiBaoCaoDonVi: Cán bộ đại đội gửi báo cáo nhu cầu về tiểu đoàn */
CREATE OR ALTER PROCEDURE dbo.sp_GuiBaoCaoDonVi
    @MaBaoCao             VARCHAR(20),
    @NguoiGui             VARCHAR(20),
    @NgayGui              DATETIME2(0) = NULL,
    @BoQuaKiemTraDinhMuc  BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @MaDot VARCHAR(20);
    DECLARE @MaDonVi VARCHAR(20);
    DECLARE @TrangThaiBC NVARCHAR(30);
    DECLARE @LoaiDot NVARCHAR(50);
    DECLARE @TrangThaiDot NVARCHAR(30);
    DECLARE @ThoiDiem DATETIME2(0) = ISNULL(@NgayGui, SYSDATETIME());
    DECLARE @ErrMsg NVARCHAR(500);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT
            @MaDot = bc.MaDotCapPhat,
            @MaDonVi = bc.MaDonVi,
            @TrangThaiBC = bc.TrangThai,
            @LoaiDot = dcp.LoaiDot,
            @TrangThaiDot = dcp.TrangThai
        FROM dbo.BaoCaoCapPhatDonVi bc WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.DotCapPhat dcp ON dcp.MaDotCapPhat = bc.MaDotCapPhat
        WHERE bc.MaBaoCao = @MaBaoCao;

        IF @TrangThaiBC IS NULL
            THROW 50120, N'Không tìm thấy báo cáo cấp phát đơn vị.', 1;

        IF @TrangThaiBC NOT IN (N'Đang lập', N'Yêu cầu sửa')
            THROW 50121, N'Chỉ được gửi báo cáo đang ở trạng thái Đang lập hoặc Yêu cầu sửa.', 1;

        IF @TrangThaiDot <> N'Đang mở'
            THROW 50122, N'Đợt cấp phát không ở trạng thái Đang mở, không thể tiếp nhận gửi báo cáo.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.NguoiDung
            WHERE MaNguoiDung = @NguoiGui
              AND TrangThai = N'Đang hoạt động'
              AND (MaVaiTro <> 'VT_CBDD' OR MaDonVi = @MaDonVi)
        )
            THROW 50123, N'Người gửi báo cáo không hợp lệ hoặc không phụ trách đúng đại đội này.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietBaoCaoCapPhat WHERE MaBaoCao = @MaBaoCao)
            THROW 50124, N'Báo cáo phải có ít nhất 01 dòng nhu cầu quân nhân trước khi gửi.', 1;

        -- Kiểm tra quân nhân đã có thông số kích cỡ đối với mặt hàng CoKichCo = 1
        SELECT TOP 1
            @ErrMsg = CONCAT(
                N'Quân nhân ', ct.MaQuanNhan, N' chưa được cập nhật kích cỡ cho mặt hàng ', ct.MaQuanTrang, N'.'
            )
        FROM dbo.ChiTietBaoCaoCapPhat ct
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = ct.MaQuanTrang
        LEFT JOIN dbo.ThongSoQuanNhan ts
            ON ts.MaQuanNhan = ct.MaQuanNhan AND ts.MaQuanTrang = ct.MaQuanTrang
        WHERE ct.MaBaoCao = @MaBaoCao
          AND qt.CoKichCo = 1
          AND ts.MaKichCo IS NULL;

        IF @ErrMsg IS NOT NULL
            THROW 50125, @ErrMsg, 1;

        -- Nếu đợt Định kỳ và không bỏ qua đối chiếu: không đề nghị vượt tiêu chuẩn còn được cấp
        IF @LoaiDot = N'Định kỳ' AND @BoQuaKiemTraDinhMuc = 0
        BEGIN
            DECLARE @NgayDoiChieu DATE = CAST(@ThoiDiem AS DATE);

            SELECT TOP 1
                @ErrMsg = CONCAT(
                    N'Đề nghị cho quân nhân ', ct.MaQuanNhan,
                    N' mặt hàng ', ct.MaQuanTrang,
                    N' (SL=', ct.SoLuong,
                    N') vượt mức còn được cấp theo tiêu chuẩn (',
                    CASE
                        WHEN tc.MaTieuChuan IS NULL THEN 0
                        WHEN tc.SoLuongDinhMuc - ISNULL(ls.DaNhan, 0) > 0 THEN tc.SoLuongDinhMuc - ISNULL(ls.DaNhan, 0)
                        ELSE 0
                    END, N').'
                )
            FROM dbo.ChiTietBaoCaoCapPhat ct
            INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = ct.MaQuanNhan
            LEFT JOIN dbo.TieuChuanCapPhat tc
                ON tc.MaQuanTrang = ct.MaQuanTrang AND tc.DoiTuong = qn.DoiTuong
            OUTER APPLY (
                SELECT SUM(cp.SoLuong) AS DaNhan
                FROM dbo.CapPhatCaNhan cp
                WHERE cp.MaQuanNhan = ct.MaQuanNhan
                  AND cp.MaQuanTrang = ct.MaQuanTrang
                  AND cp.TrangThaiSuDung IN (N'Đang sử dụng', N'Hư hỏng')
                  AND cp.HanSuDung > @NgayDoiChieu
            ) ls
            WHERE ct.MaBaoCao = @MaBaoCao
              AND ct.SoLuong > CASE
                                   WHEN tc.MaTieuChuan IS NULL THEN 0
                                   WHEN tc.SoLuongDinhMuc - ISNULL(ls.DaNhan, 0) > 0 THEN tc.SoLuongDinhMuc - ISNULL(ls.DaNhan, 0)
                                   ELSE 0
                               END;

            IF @ErrMsg IS NOT NULL
                THROW 50126, @ErrMsg, 1;
        END

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        UPDATE dbo.BaoCaoCapPhatDonVi
        SET TrangThai = N'Đã gửi',
            NguoiGui = @NguoiGui,
            NgayGui = @ThoiDiem
        WHERE MaBaoCao = @MaBaoCao;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 6. sp_YeuCauSuaBaoCaoDonVi: Cán bộ quân nhu trả lại báo cáo đã gửi để đại đội chỉnh sửa */
CREATE OR ALTER PROCEDURE dbo.sp_YeuCauSuaBaoCaoDonVi
    @MaBaoCao VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TrangThai NVARCHAR(30);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThai = TrangThai
        FROM dbo.BaoCaoCapPhatDonVi WITH (UPDLOCK, HOLDLOCK)
        WHERE MaBaoCao = @MaBaoCao;

        IF @TrangThai IS NULL
            THROW 50127, N'Không tìm thấy báo cáo cấp phát đơn vị.', 1;

        IF @TrangThai <> N'Đã gửi'
            THROW 50128, N'Chỉ được yêu cầu sửa báo cáo đang ở trạng thái Đã gửi.', 1;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        UPDATE dbo.BaoCaoCapPhatDonVi
        SET TrangThai = N'Yêu cầu sửa'
        WHERE MaBaoCao = @MaBaoCao;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 7. sp_ChotNhuCauDotCapPhat: Chốt các báo cáo Đã gửi -> Đã chốt và ghi SoLuongNhuCauChot */
CREATE OR ALTER PROCEDURE dbo.sp_ChotNhuCauDotCapPhat
    @MaDotCapPhat VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TrangThaiDot NVARCHAR(30);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThaiDot = TrangThai
        FROM dbo.DotCapPhat WITH (UPDLOCK, HOLDLOCK)
        WHERE MaDotCapPhat = @MaDotCapPhat;

        IF @TrangThaiDot IS NULL
            THROW 50130, N'Không tìm thấy đợt cấp phát.', 1;

        IF @TrangThaiDot <> N'Đang mở'
            THROW 50131, N'Chỉ được chốt nhu cầu khi đợt cấp phát ở trạng thái Đang mở.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.BaoCaoCapPhatDonVi
            WHERE MaDotCapPhat = @MaDotCapPhat
              AND TrangThai = N'Đã gửi'
        )
            THROW 50132, N'Đợt cấp phát chưa có báo cáo nào ở trạng thái Đã gửi để chốt nhu cầu.', 1;

        IF EXISTS (
            SELECT 1
            FROM dbo.BaoCaoCapPhatDonVi
            WHERE MaDotCapPhat = @MaDotCapPhat
              AND TrangThai IN (N'Đang lập', N'Yêu cầu sửa')
        )
            THROW 50133, N'Vẫn còn báo cáo đại đội ở trạng thái Đang lập hoặc Yêu cầu sửa chưa gửi về tiểu đoàn.', 1;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowChotNhuCau', @value = 1;

        UPDATE dbo.BaoCaoCapPhatDonVi
        SET TrangThai = N'Đã chốt'
        WHERE MaDotCapPhat = @MaDotCapPhat
          AND TrangThai = N'Đã gửi';

        UPDATE dq
        SET dq.SoLuongNhuCauChot = ISNULL(agg.TongNhuCau, 0)
        FROM dbo.DotCapPhat_QuanTrang dq
        LEFT JOIN (
            SELECT ct.MaQuanTrang, SUM(ct.SoLuong) AS TongNhuCau
            FROM dbo.BaoCaoCapPhatDonVi bc
            INNER JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
            WHERE bc.MaDotCapPhat = @MaDotCapPhat
              AND bc.TrangThai = N'Đã chốt'
            GROUP BY ct.MaQuanTrang
        ) agg ON agg.MaQuanTrang = dq.MaQuanTrang
        WHERE dq.MaDotCapPhat = @MaDotCapPhat;

        UPDATE dbo.DotCapPhat
        SET TrangThai = N'Đã chốt nhu cầu'
        WHERE MaDotCapPhat = @MaDotCapPhat;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowChotNhuCau', @value = NULL;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowChotNhuCau', @value = NULL;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 8. sp_LapPhieuXuatTuDot: Lập phiếu xuất Nháp (chung hoặc theo 1 đại đội) từ báo cáo Đã chốt */
CREATE OR ALTER PROCEDURE dbo.sp_LapPhieuXuatTuDot
    @MaPhieuXuat   VARCHAR(20),
    @MaDotCapPhat  VARCHAR(20),
    @NguoiLap      VARCHAR(20),
    @MaDonViNhan   VARCHAR(20) = NULL,
    @NgayLap       DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @MaKho VARCHAR(20);
    DECLARE @TrangThaiDot NVARCHAR(30);
    DECLARE @ThoiDiem DATETIME2(0) = ISNULL(@NgayLap, SYSDATETIME());
    DECLARE @ErrMsg NVARCHAR(500);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @MaKho = MaKho, @TrangThaiDot = TrangThai
        FROM dbo.DotCapPhat WITH (UPDLOCK, HOLDLOCK)
        WHERE MaDotCapPhat = @MaDotCapPhat;

        IF @TrangThaiDot IS NULL
            THROW 50135, N'Không tìm thấy đợt cấp phát.', 1;

        IF @TrangThaiDot NOT IN (N'Đã chốt nhu cầu', N'Đang cấp phát')
            THROW 50136, N'Đợt cấp phát phải ở trạng thái Đã chốt nhu cầu hoặc Đang cấp phát để lập phiếu xuất.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.BaoCaoCapPhatDonVi
            WHERE MaDotCapPhat = @MaDotCapPhat
              AND TrangThai = N'Đã chốt'
              AND (@MaDonViNhan IS NULL OR MaDonVi = @MaDonViNhan)
        )
            THROW 50137, N'Không có báo cáo Đã chốt nào phù hợp để tổng hợp lập phiếu xuất.', 1;

        SELECT TOP 1
            @ErrMsg = CONCAT(N'Quân nhân ', ct.MaQuanNhan, N' thiếu kích cỡ mặt hàng ', ct.MaQuanTrang, N'.')
        FROM dbo.BaoCaoCapPhatDonVi bc
        INNER JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = ct.MaQuanTrang
        LEFT JOIN dbo.ThongSoQuanNhan ts
            ON ts.MaQuanNhan = ct.MaQuanNhan AND ts.MaQuanTrang = ct.MaQuanTrang
        WHERE bc.MaDotCapPhat = @MaDotCapPhat
          AND bc.TrangThai = N'Đã chốt'
          AND (@MaDonViNhan IS NULL OR bc.MaDonVi = @MaDonViNhan)
          AND qt.CoKichCo = 1
          AND ts.MaKichCo IS NULL;

        IF @ErrMsg IS NOT NULL
            THROW 50138, @ErrMsg, 1;

        INSERT INTO dbo.PhieuXuatKho (MaPhieuXuat, MaKho, MaDotCapPhat, MaDonViNhan, NgayLap, NguoiLap, LoaiXuat, TrangThai)
        VALUES (@MaPhieuXuat, @MaKho, @MaDotCapPhat, @MaDonViNhan, @ThoiDiem, @NguoiLap, N'Theo đợt', N'Nháp');

        INSERT INTO dbo.ChiTietPhieuXuat (MaPhieuXuat, MaQuanTrang, SoLuong)
        SELECT @MaPhieuXuat, ct.MaQuanTrang, SUM(ct.SoLuong)
        FROM dbo.BaoCaoCapPhatDonVi bc
        INNER JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
        WHERE bc.MaDotCapPhat = @MaDotCapPhat
          AND bc.TrangThai = N'Đã chốt'
          AND (@MaDonViNhan IS NULL OR bc.MaDonVi = @MaDonViNhan)
        GROUP BY ct.MaQuanTrang;

        INSERT INTO dbo.ChiTietPhieuXuat_QuanNhan (MaPhieuXuat, MaQuanTrang, MaQuanNhan, MaKichCo, SoLuong)
        SELECT
            @MaPhieuXuat,
            ct.MaQuanTrang,
            ct.MaQuanNhan,
            CASE WHEN qt.CoKichCo = 0 THEN 'KC_KAD' ELSE ts.MaKichCo END,
            ct.SoLuong
        FROM dbo.BaoCaoCapPhatDonVi bc
        INNER JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = ct.MaQuanTrang
        LEFT JOIN dbo.ThongSoQuanNhan ts
            ON ts.MaQuanNhan = ct.MaQuanNhan AND ts.MaQuanTrang = ct.MaQuanTrang
        WHERE bc.MaDotCapPhat = @MaDotCapPhat
          AND bc.TrangThai = N'Đã chốt'
          AND (@MaDonViNhan IS NULL OR bc.MaDonVi = @MaDonViNhan);

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        UPDATE dbo.BaoCaoCapPhatDonVi
        SET TrangThai = N'Đã gộp vào phiếu'
        WHERE MaDotCapPhat = @MaDotCapPhat
          AND TrangThai = N'Đã chốt'
          AND (@MaDonViNhan IS NULL OR MaDonVi = @MaDonViNhan);

        UPDATE dbo.DotCapPhat
        SET TrangThai = N'Đang cấp phát'
        WHERE MaDotCapPhat = @MaDotCapPhat
          AND TrangThai = N'Đã chốt nhu cầu';

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 9. sp_GuiDuyetPhieuXuat: Kiểm tra khớp tổng phân bổ & nhu cầu chốt rồi chuyển Chờ duyệt */
CREATE OR ALTER PROCEDURE dbo.sp_GuiDuyetPhieuXuat
    @MaPhieuXuat      VARCHAR(20),
    @ChoPhepVuotChot  BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TrangThai NVARCHAR(30);
    DECLARE @MaDot VARCHAR(20);
    DECLARE @LoaiXuat NVARCHAR(50);
    DECLARE @ErrMsg NVARCHAR(500);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThai = TrangThai, @MaDot = MaDotCapPhat, @LoaiXuat = LoaiXuat
        FROM dbo.PhieuXuatKho WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuXuat = @MaPhieuXuat;

        IF @TrangThai IS NULL
            THROW 50140, N'Không tìm thấy phiếu xuất kho.', 1;

        IF @TrangThai <> N'Nháp'
            THROW 50141, N'Chỉ được gửi duyệt phiếu xuất kho ở trạng thái Nháp.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietPhieuXuat WHERE MaPhieuXuat = @MaPhieuXuat)
            THROW 50142, N'Phiếu xuất kho phải có ít nhất 01 dòng mặt hàng trước khi gửi duyệt.', 1;

        SELECT TOP 1
            @ErrMsg = CONCAT(
                N'Mặt hàng ', ct.MaQuanTrang, N' có ChiTietPhieuXuat.SoLuong = ', ct.SoLuong,
                N' nhưng tổng phân bổ quân nhân = ', ISNULL(pb.TongPhanBo, 0), N'.'
            )
        FROM dbo.ChiTietPhieuXuat ct
        LEFT JOIN (
            SELECT MaPhieuXuat, MaQuanTrang, SUM(SoLuong) AS TongPhanBo
            FROM dbo.ChiTietPhieuXuat_QuanNhan
            WHERE MaPhieuXuat = @MaPhieuXuat
            GROUP BY MaPhieuXuat, MaQuanTrang
        ) pb ON pb.MaPhieuXuat = ct.MaPhieuXuat AND pb.MaQuanTrang = ct.MaQuanTrang
        WHERE ct.MaPhieuXuat = @MaPhieuXuat
          AND ISNULL(pb.TongPhanBo, 0) <> ct.SoLuong;

        IF @ErrMsg IS NOT NULL
            THROW 50143, @ErrMsg, 1;

        IF @LoaiXuat = N'Theo đợt' AND @MaDot IS NOT NULL AND @ChoPhepVuotChot = 0
        BEGIN
            SELECT TOP 1
                @ErrMsg = CONCAT(
                    N'Tổng phân bổ mặt hàng ', dq.MaQuanTrang,
                    N' trong đợt ', @MaDot, N' (', ISNULL(tong.TongPB, 0),
                    N') vượt quá SoLuongNhuCauChot (', ISNULL(dq.SoLuongNhuCauChot, 0), N').'
                )
            FROM dbo.DotCapPhat_QuanTrang dq
            INNER JOIN dbo.ChiTietPhieuXuat ctCur
                ON ctCur.MaPhieuXuat = @MaPhieuXuat AND ctCur.MaQuanTrang = dq.MaQuanTrang
            OUTER APPLY (
                SELECT SUM(pb.SoLuong) AS TongPB
                FROM dbo.PhieuXuatKho px
                INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb ON pb.MaPhieuXuat = px.MaPhieuXuat
                WHERE px.MaDotCapPhat = @MaDot
                  AND px.TrangThai <> N'Đã hủy'
                  AND pb.MaQuanTrang = dq.MaQuanTrang
            ) tong
            WHERE dq.MaDotCapPhat = @MaDot
              AND ISNULL(tong.TongPB, 0) > ISNULL(dq.SoLuongNhuCauChot, 0);

            IF @ErrMsg IS NOT NULL
                THROW 50144, @ErrMsg, 1;
        END

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        UPDATE dbo.PhieuXuatKho
        SET TrangThai = N'Chờ duyệt'
        WHERE MaPhieuXuat = @MaPhieuXuat;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 10. sp_PheDuyetPhieuXuat: Người có thẩm quyền phê duyệt phiếu xuất (Chờ duyệt -> Đã duyệt) */
CREATE OR ALTER PROCEDURE dbo.sp_PheDuyetPhieuXuat
    @MaPhieuXuat  VARCHAR(20),
    @NguoiDuyet   VARCHAR(20),
    @NgayDuyet    DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TrangThai NVARCHAR(30);
    DECLARE @ThoiDiem DATETIME2(0) = ISNULL(@NgayDuyet, SYSDATETIME());
    DECLARE @ErrMsg NVARCHAR(500);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThai = TrangThai
        FROM dbo.PhieuXuatKho WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuXuat = @MaPhieuXuat;

        IF @TrangThai IS NULL
            THROW 50145, N'Không tìm thấy phiếu xuất kho.', 1;

        IF @TrangThai <> N'Chờ duyệt'
            THROW 50146, N'Chỉ được phê duyệt phiếu xuất kho đang ở trạng thái Chờ duyệt.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.NguoiDung
            WHERE MaNguoiDung = @NguoiDuyet
              AND TrangThai = N'Đang hoạt động'
              AND MaVaiTro IN ('VT_PHEDUYET', 'VT_CBQN')
        )
            THROW 50147, N'Người duyệt không tồn tại hoặc không có thẩm quyền phê duyệt.', 1;

        SELECT TOP 1
            @ErrMsg = CONCAT(N'Mặt hàng ', ct.MaQuanTrang, N' có tổng phân bổ không khớp ChiTietPhieuXuat.')
        FROM dbo.ChiTietPhieuXuat ct
        LEFT JOIN (
            SELECT MaPhieuXuat, MaQuanTrang, SUM(SoLuong) AS TongPhanBo
            FROM dbo.ChiTietPhieuXuat_QuanNhan
            WHERE MaPhieuXuat = @MaPhieuXuat
            GROUP BY MaPhieuXuat, MaQuanTrang
        ) pb ON pb.MaPhieuXuat = ct.MaPhieuXuat AND pb.MaQuanTrang = ct.MaQuanTrang
        WHERE ct.MaPhieuXuat = @MaPhieuXuat
          AND ISNULL(pb.TongPhanBo, 0) <> ct.SoLuong;

        IF @ErrMsg IS NOT NULL
            THROW 50148, @ErrMsg, 1;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        UPDATE dbo.PhieuXuatKho
        SET TrangThai = N'Đã duyệt',
            NguoiDuyet = @NguoiDuyet,
            NgayDuyet = @ThoiDiem
        WHERE MaPhieuXuat = @MaPhieuXuat;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 11. sp_XacNhanXuatKho: Thủ kho xác nhận xuất kho và trừ TonKho đúng 01 lần (ACID) */
CREATE OR ALTER PROCEDURE dbo.sp_XacNhanXuatKho
    @MaPhieuXuat  VARCHAR(20),
    @NguoiXuat    VARCHAR(20),
    @NgayXuat     DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @MaKho VARCHAR(20);
    DECLARE @TrangThai NVARCHAR(30);
    DECLARE @ThoiDiem DATETIME2(0) = ISNULL(@NgayXuat, SYSDATETIME());
    DECLARE @ErrMsg NVARCHAR(500);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @MaKho = MaKho, @TrangThai = TrangThai
        FROM dbo.PhieuXuatKho WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuXuat = @MaPhieuXuat;

        IF @TrangThai IS NULL
            THROW 50150, N'Không tìm thấy phiếu xuất kho.', 1;

        IF @TrangThai <> N'Đã duyệt'
            THROW 50151, N'Chỉ phiếu xuất đã phê duyệt (Đã duyệt) mới được phép xác nhận xuất kho.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.NguoiDung
            WHERE MaNguoiDung = @NguoiXuat
              AND TrangThai = N'Đang hoạt động'
              AND MaVaiTro = 'VT_THUKHO'
        )
            THROW 50152, N'Người xác nhận xuất kho phải là Thủ kho đang hoạt động.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.ChiTietPhieuXuat_QuanNhan WHERE MaPhieuXuat = @MaPhieuXuat)
            THROW 50153, N'Phiếu xuất chưa có chi tiết phân bổ quân nhân theo kích cỡ.', 1;

        SELECT TOP 1
            @ErrMsg = CONCAT(N'Mặt hàng ', ct.MaQuanTrang, N' có tổng phân bổ không bằng số lượng xuất.')
        FROM dbo.ChiTietPhieuXuat ct
        LEFT JOIN (
            SELECT MaPhieuXuat, MaQuanTrang, SUM(SoLuong) AS TongPB
            FROM dbo.ChiTietPhieuXuat_QuanNhan
            WHERE MaPhieuXuat = @MaPhieuXuat
            GROUP BY MaPhieuXuat, MaQuanTrang
        ) pb ON pb.MaPhieuXuat = ct.MaPhieuXuat AND pb.MaQuanTrang = ct.MaQuanTrang
        WHERE ct.MaPhieuXuat = @MaPhieuXuat
          AND ISNULL(pb.TongPB, 0) <> ct.SoLuong;

        IF @ErrMsg IS NOT NULL
            THROW 50154, @ErrMsg, 1;

        -- Khóa dòng tồn kho và kiểm tra đủ số lượng theo từng (MaQuanTrang, MaKichCo)
        SELECT TOP 1
            @ErrMsg = CONCAT(
                N'Không đủ tồn kho tại ', @MaKho, N' cho (', grp.MaQuanTrang, N', ', grp.MaKichCo,
                N'): tồn hiện hành = ', ISNULL(tk.SoLuong, 0),
                N', yêu cầu xuất = ', grp.TongXuatTheoKichCo, N'.'
            )
        FROM (
            SELECT MaQuanTrang, MaKichCo, SUM(SoLuong) AS TongXuatTheoKichCo
            FROM dbo.ChiTietPhieuXuat_QuanNhan
            WHERE MaPhieuXuat = @MaPhieuXuat
            GROUP BY MaQuanTrang, MaKichCo
        ) grp
        LEFT JOIN dbo.TonKho tk WITH (UPDLOCK, HOLDLOCK)
            ON tk.MaKho = @MaKho
           AND tk.MaQuanTrang = grp.MaQuanTrang
           AND tk.MaKichCo = grp.MaKichCo
        WHERE ISNULL(tk.SoLuong, 0) < grp.TongXuatTheoKichCo;

        IF @ErrMsg IS NOT NULL
            THROW 50155, @ErrMsg, 1;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowTonKhoWrite', @value = 1;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        UPDATE tk
        SET tk.SoLuong = tk.SoLuong - grp.TongXuatTheoKichCo
        FROM dbo.TonKho tk
        INNER JOIN (
            SELECT MaQuanTrang, MaKichCo, SUM(SoLuong) AS TongXuatTheoKichCo
            FROM dbo.ChiTietPhieuXuat_QuanNhan
            WHERE MaPhieuXuat = @MaPhieuXuat
            GROUP BY MaQuanTrang, MaKichCo
        ) grp
            ON tk.MaKho = @MaKho
           AND tk.MaQuanTrang = grp.MaQuanTrang
           AND tk.MaKichCo = grp.MaKichCo;

        UPDATE dbo.PhieuXuatKho
        SET TrangThai = N'Đã xuất kho',
            NguoiXuat = @NguoiXuat,
            NgayXuat = @ThoiDiem
        WHERE MaPhieuXuat = @MaPhieuXuat;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowTonKhoWrite', @value = NULL;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowTonKhoWrite', @value = NULL;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 12. sp_HuyPhieuXuat: Hủy phiếu xuất chưa xuất kho */
CREATE OR ALTER PROCEDURE dbo.sp_HuyPhieuXuat
    @MaPhieuXuat VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TrangThai NVARCHAR(30);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThai = TrangThai
        FROM dbo.PhieuXuatKho WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuXuat = @MaPhieuXuat;

        IF @TrangThai IS NULL
            THROW 50157, N'Không tìm thấy phiếu xuất kho.', 1;

        IF @TrangThai NOT IN (N'Nháp', N'Chờ duyệt', N'Đã duyệt')
            THROW 50158, N'Chỉ được hủy phiếu xuất chưa thực hiện xuất kho.', 1;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = 1;

        UPDATE dbo.PhieuXuatKho
        SET TrangThai = N'Đã hủy'
        WHERE MaPhieuXuat = @MaPhieuXuat;

        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* 13. sp_GhiNhanCapPhatCaNhan: Ghi nhận thực nhận cho quân nhân & tự tính HanSuDung */
CREATE OR ALTER PROCEDURE dbo.sp_GhiNhanCapPhatCaNhan
    @MaCapPhat        VARCHAR(20),
    @MaPhieuXuat      VARCHAR(20),
    @MaQuanTrang      VARCHAR(20),
    @MaQuanNhan       VARCHAR(20),
    @SoLuong          INT,
    @NgayNhan         DATE = NULL,
    @TrangThaiSuDung  NVARCHAR(30) = N'Đang sử dụng'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Ngay DATE = ISNULL(@NgayNhan, CAST(SYSDATETIME() AS DATE));
    DECLARE @TrangThaiPX NVARCHAR(30);
    DECLARE @SoLuongPhanBo INT;
    DECLARE @DaThucNhan INT;
    DECLARE @NienHan INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThaiPX = TrangThai
        FROM dbo.PhieuXuatKho
        WHERE MaPhieuXuat = @MaPhieuXuat;

        IF @TrangThaiPX <> N'Đã xuất kho'
            THROW 50160, N'Chỉ được ghi nhận thực nhận khi phiếu xuất đã ở trạng thái Đã xuất kho.', 1;

        SELECT @SoLuongPhanBo = SoLuong
        FROM dbo.ChiTietPhieuXuat_QuanNhan WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuXuat = @MaPhieuXuat
          AND MaQuanTrang = @MaQuanTrang
          AND MaQuanNhan = @MaQuanNhan;

        IF @SoLuongPhanBo IS NULL
            THROW 50161, N'Không tồn tại dòng phân bổ tương ứng trong ChiTietPhieuXuat_QuanNhan.', 1;

        SELECT @DaThucNhan = ISNULL(SUM(SoLuong), 0)
        FROM dbo.CapPhatCaNhan WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuXuat = @MaPhieuXuat
          AND MaQuanTrang = @MaQuanTrang
          AND MaQuanNhan = @MaQuanNhan;

        IF (@DaThucNhan + @SoLuong) > @SoLuongPhanBo
            THROW 50162, N'Số lượng thực nhận cộng dồn vượt quá số lượng đã phân bổ.', 1;

        SELECT @NienHan = tc.NienHan
        FROM dbo.QuanNhan qn
        LEFT JOIN dbo.TieuChuanCapPhat tc
            ON tc.MaQuanTrang = @MaQuanTrang AND tc.DoiTuong = qn.DoiTuong
        WHERE qn.MaQuanNhan = @MaQuanNhan;

        DECLARE @HanSuDung DATE = DATEADD(MONTH, ISNULL(@NienHan, 12), @Ngay);

        INSERT INTO dbo.CapPhatCaNhan (MaCapPhat, MaPhieuXuat, MaQuanTrang, MaQuanNhan, SoLuong, NgayNhan, HanSuDung, TrangThaiSuDung)
        VALUES (@MaCapPhat, @MaPhieuXuat, @MaQuanTrang, @MaQuanNhan, @SoLuong, @Ngay, @HanSuDung, @TrangThaiSuDung);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* 14. sp_DongDotCapPhat: Đóng đợt cấp phát sau khi các phiếu xuất liên quan đã xử lý xong */
CREATE OR ALTER PROCEDURE dbo.sp_DongDotCapPhat
    @MaDotCapPhat VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TrangThai NVARCHAR(30);

    SELECT @TrangThai = TrangThai
    FROM dbo.DotCapPhat
    WHERE MaDotCapPhat = @MaDotCapPhat;

    IF @TrangThai IS NULL
        THROW 50165, N'Không tìm thấy đợt cấp phát.', 1;

    IF @TrangThai IN (N'Đã đóng', N'Đã hủy')
        THROW 50166, N'Đợt cấp phát đã đóng hoặc đã hủy trước đó.', 1;

    IF EXISTS (
        SELECT 1
        FROM dbo.PhieuXuatKho
        WHERE MaDotCapPhat = @MaDotCapPhat
          AND TrangThai IN (N'Nháp', N'Chờ duyệt', N'Đã duyệt')
    )
        THROW 50167, N'Không thể đóng đợt khi vẫn còn phiếu xuất kho chưa xác nhận xuất hoặc chưa hủy.', 1;

    UPDATE dbo.DotCapPhat
    SET TrangThai = N'Đã đóng'
    WHERE MaDotCapPhat = @MaDotCapPhat;
END;
GO

/* 15. sp_BaoCaoNhapXuatTon: Báo cáo Nhập - Xuất (theo kích cỡ phân bổ) - Tồn theo kỳ */
CREATE OR ALTER PROCEDURE dbo.sp_BaoCaoNhapXuatTon
    @TuNgay   DATETIME2(0) = NULL,
    @DenNgay  DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    WITH NhapKy AS (
        SELECT pn.MaKho, ct.MaQuanTrang, ct.MaKichCo, SUM(ct.SoLuong) AS TongNhap
        FROM dbo.PhieuNhapKho pn
        INNER JOIN dbo.ChiTietPhieuNhap ct ON ct.MaPhieuNhap = pn.MaPhieuNhap
        WHERE pn.TrangThai = N'Đã xác nhận'
          AND (@TuNgay IS NULL OR pn.NgayNhap >= @TuNgay)
          AND (@DenNgay IS NULL OR pn.NgayNhap <= @DenNgay)
        GROUP BY pn.MaKho, ct.MaQuanTrang, ct.MaKichCo
    ),
    XuatKy AS (
        SELECT px.MaKho, pb.MaQuanTrang, pb.MaKichCo, SUM(pb.SoLuong) AS TongXuat
        FROM dbo.PhieuXuatKho px
        INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb ON pb.MaPhieuXuat = px.MaPhieuXuat
        WHERE px.TrangThai = N'Đã xuất kho'
          AND (@TuNgay IS NULL OR px.NgayXuat >= @TuNgay)
          AND (@DenNgay IS NULL OR px.NgayXuat <= @DenNgay)
        GROUP BY px.MaKho, pb.MaQuanTrang, pb.MaKichCo
    ),
    ToHop AS (
        SELECT MaKho, MaQuanTrang, MaKichCo FROM dbo.TonKho
        UNION
        SELECT MaKho, MaQuanTrang, MaKichCo FROM NhapKy
        UNION
        SELECT MaKho, MaQuanTrang, MaKichCo FROM XuatKy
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
        ISNULL(nk.TongNhap, 0) AS TongNhapTrongKy,
        ISNULL(xk.TongXuat, 0) AS TongXuatTrongKy,
        ISNULL(tk.SoLuong, 0)  AS TonHienHanh
    FROM ToHop th
    INNER JOIN dbo.KhoHang k ON k.MaKho = th.MaKho
    INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = th.MaQuanTrang
    INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = th.MaKichCo
    LEFT JOIN NhapKy nk ON nk.MaKho = th.MaKho AND nk.MaQuanTrang = th.MaQuanTrang AND nk.MaKichCo = th.MaKichCo
    LEFT JOIN XuatKy xk ON xk.MaKho = th.MaKho AND xk.MaQuanTrang = th.MaQuanTrang AND xk.MaKichCo = th.MaKichCo
    LEFT JOIN dbo.TonKho tk ON tk.MaKho = th.MaKho AND tk.MaQuanTrang = th.MaQuanTrang AND tk.MaKichCo = th.MaKichCo
    ORDER BY th.MaQuanTrang, th.MaKichCo;
END;
GO

PRINT N'[OK] Đã tạo thành công 15 Stored Procedures nghiệp vụ và báo cáo.';
GO
