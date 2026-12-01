/* 10 FUNCTIONS NGHIỆP VỤ (6 SCALAR FUNCTIONS + 4 TABLE-VALUED FUNCTIONS) */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE QuanLyQuanTrang;
GO

/* ============================================================================
   PHẦN 1: 6 SCALAR FUNCTIONS
   ============================================================================ */

-- 1. fn_LayKichCoHienHanh: Trả về mã kích cỡ hiện hành của quân nhân đối với mặt hàng
--    (trả về 'KC_KAD' nếu mặt hàng CoKichCo = 0; NULL nếu chưa khai báo thông số)
CREATE OR ALTER FUNCTION dbo.fn_LayKichCoHienHanh (
    @MaQuanNhan   VARCHAR(20),
    @MaQuanTrang  VARCHAR(20)
)
RETURNS VARCHAR(20)
AS
BEGIN
    DECLARE @CoKichCo BIT;
    DECLARE @MaKichCo VARCHAR(20);

    SELECT @CoKichCo = CoKichCo
    FROM dbo.DM_QuanTrang
    WHERE MaQuanTrang = @MaQuanTrang;

    IF @CoKichCo IS NULL
        RETURN NULL;

    IF @CoKichCo = 0
        RETURN 'KC_KAD';

    SELECT @MaKichCo = MaKichCo
    FROM dbo.ThongSoQuanNhan
    WHERE MaQuanNhan = @MaQuanNhan
      AND MaQuanTrang = @MaQuanTrang;

    RETURN @MaKichCo;
END;
GO

-- 2. fn_TinhHanSuDung: Tính hạn sử dụng = NgayNhan + NienHan (tháng) theo đối tượng hưởng
CREATE OR ALTER FUNCTION dbo.fn_TinhHanSuDung (
    @MaQuanNhan   VARCHAR(20),
    @MaQuanTrang  VARCHAR(20),
    @NgayNhan     DATE
)
RETURNS DATE
AS
BEGIN
    DECLARE @NienHan INT;
    DECLARE @Ngay DATE = ISNULL(@NgayNhan, CAST(SYSDATETIME() AS DATE));

    SELECT @NienHan = tc.NienHan
    FROM dbo.QuanNhan qn
    INNER JOIN dbo.TieuChuanCapPhat tc
        ON tc.DoiTuong = qn.DoiTuong
       AND tc.MaQuanTrang = @MaQuanTrang
    WHERE qn.MaQuanNhan = @MaQuanNhan;

    IF @NienHan IS NULL
        RETURN NULL;

    RETURN DATEADD(MONTH, @NienHan, @Ngay);
END;
GO

-- 3. fn_TinhSoLuongDaNhanConHieuLuc: Tổng số lượng thực nhận còn hạn sử dụng tại ngày tra cứu
CREATE OR ALTER FUNCTION dbo.fn_TinhSoLuongDaNhanConHieuLuc (
    @MaQuanNhan   VARCHAR(20),
    @MaQuanTrang  VARCHAR(20),
    @NgayTraCuu   DATE = NULL
)
RETURNS INT
AS
BEGIN
    DECLARE @Ngay DATE = ISNULL(@NgayTraCuu, CAST(SYSDATETIME() AS DATE));
    DECLARE @Tong INT;

    SELECT @Tong = ISNULL(SUM(cp.SoLuong), 0)
    FROM dbo.CapPhatCaNhan cp
    WHERE cp.MaQuanNhan = @MaQuanNhan
      AND cp.MaQuanTrang = @MaQuanTrang
      AND cp.TrangThaiSuDung IN (N'Đang sử dụng', N'Hư hỏng')
      AND cp.HanSuDung > @Ngay;

    RETURN @Tong;
END;
GO

-- 4. fn_TinhSoLuongConDuocCap: Định mức được hưởng trừ lượng đã nhận còn hiệu lực (>= 0)
CREATE OR ALTER FUNCTION dbo.fn_TinhSoLuongConDuocCap (
    @MaQuanNhan   VARCHAR(20),
    @MaQuanTrang  VARCHAR(20),
    @NgayTraCuu   DATE = NULL
)
RETURNS INT
AS
BEGIN
    DECLARE @Ngay DATE = ISNULL(@NgayTraCuu, CAST(SYSDATETIME() AS DATE));
    DECLARE @DinhMuc INT;
    DECLARE @DaNhan INT;

    SELECT @DinhMuc = tc.SoLuongDinhMuc
    FROM dbo.QuanNhan qn
    INNER JOIN dbo.TieuChuanCapPhat tc
        ON tc.DoiTuong = qn.DoiTuong
       AND tc.MaQuanTrang = @MaQuanTrang
    WHERE qn.MaQuanNhan = @MaQuanNhan
      AND qn.TrangThai = N'Đang công tác';

    IF @DinhMuc IS NULL
        RETURN 0;

    SET @DaNhan = dbo.fn_TinhSoLuongDaNhanConHieuLuc(@MaQuanNhan, @MaQuanTrang, @Ngay);

    IF @DinhMuc - @DaNhan > 0
        RETURN @DinhMuc - @DaNhan;

    RETURN 0;
END;
GO

-- 5. fn_KiemTraTonKhoKhaDung: Số lượng tồn hiện hành tại kho theo mặt hàng và kích cỡ
CREATE OR ALTER FUNCTION dbo.fn_KiemTraTonKhoKhaDung (
    @MaKho        VARCHAR(20),
    @MaQuanTrang  VARCHAR(20),
    @MaKichCo     VARCHAR(20)
)
RETURNS INT
AS
BEGIN
    DECLARE @Ton INT;

    SELECT @Ton = SoLuong
    FROM dbo.TonKho
    WHERE MaKho = @MaKho
      AND MaQuanTrang = @MaQuanTrang
      AND MaKichCo = @MaKichCo;

    RETURN ISNULL(@Ton, 0);
END;
GO

-- 6. fn_DanhGiaTrangThaiTieuChuan: Đánh giá tình trạng hưởng tiêu chuẩn tại ngày tra cứu
CREATE OR ALTER FUNCTION dbo.fn_DanhGiaTrangThaiTieuChuan (
    @MaQuanNhan   VARCHAR(20),
    @MaQuanTrang  VARCHAR(20),
    @NgayTraCuu   DATE = NULL
)
RETURNS NVARCHAR(50)
AS
BEGIN
    DECLARE @Ngay DATE = ISNULL(@NgayTraCuu, CAST(SYSDATETIME() AS DATE));
    DECLARE @DinhMuc INT;
    DECLARE @ConHieuLuc INT;
    DECLARE @DaTungNhan INT;

    SELECT @DinhMuc = tc.SoLuongDinhMuc
    FROM dbo.QuanNhan qn
    INNER JOIN dbo.TieuChuanCapPhat tc
        ON tc.DoiTuong = qn.DoiTuong
       AND tc.MaQuanTrang = @MaQuanTrang
    WHERE qn.MaQuanNhan = @MaQuanNhan;

    IF @DinhMuc IS NULL
        RETURN N'Không thuộc diện hưởng';

    SET @ConHieuLuc = dbo.fn_TinhSoLuongDaNhanConHieuLuc(@MaQuanNhan, @MaQuanTrang, @Ngay);

    IF @ConHieuLuc >= @DinhMuc
        RETURN N'Đủ định mức';

    SELECT @DaTungNhan = COUNT(*)
    FROM dbo.CapPhatCaNhan
    WHERE MaQuanNhan = @MaQuanNhan
      AND MaQuanTrang = @MaQuanTrang;

    IF @DaTungNhan = 0
        RETURN N'Chưa cấp';

    IF @ConHieuLuc = 0
        RETURN N'Đến kỳ cấp mới';

    RETURN N'Thiếu định mức';
END;
GO

/* ============================================================================
   PHẦN 2: 4 TABLE-VALUED FUNCTIONS (3 INLINE TVF + 1 MULTI-STATEMENT TVF)
   ============================================================================ */

-- 7. fn_BangDoiChieuTieuChuanQuanNhan (Inline TVF): Bảng đối chiếu định mức chi tiết cho 01 quân nhân
CREATE OR ALTER FUNCTION dbo.fn_BangDoiChieuTieuChuanQuanNhan (
    @MaQuanNhan  VARCHAR(20),
    @NgayTraCuu  DATE = NULL
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        qn.MaQuanNhan,
        qn.HoTen,
        qn.CapBac,
        dv.MaDonVi,
        dv.TenDonVi,
        qn.DoiTuong,
        tc.MaTieuChuan,
        qt.MaQuanTrang,
        qt.TenQuanTrang,
        qt.DonViTinh,
        dbo.fn_LayKichCoHienHanh(qn.MaQuanNhan, qt.MaQuanTrang) AS MaKichCoHienHanh,
        tc.SoLuongDinhMuc,
        tc.NienHan AS NienHanThang,
        dbo.fn_TinhSoLuongDaNhanConHieuLuc(qn.MaQuanNhan, qt.MaQuanTrang, @NgayTraCuu) AS DaNhanConHieuLuc,
        dbo.fn_TinhSoLuongConDuocCap(qn.MaQuanNhan, qt.MaQuanTrang, @NgayTraCuu) AS ConDuocCap,
        dbo.fn_DanhGiaTrangThaiTieuChuan(qn.MaQuanNhan, qt.MaQuanTrang, @NgayTraCuu) AS TrangThaiTieuChuan
    FROM dbo.QuanNhan qn
    INNER JOIN dbo.DonVi dv ON dv.MaDonVi = qn.MaDonVi
    INNER JOIN dbo.TieuChuanCapPhat tc ON tc.DoiTuong = qn.DoiTuong
    INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = tc.MaQuanTrang
    WHERE qn.MaQuanNhan = @MaQuanNhan
      AND qt.TrangThai = N'Đang sử dụng'
);
GO

-- 8. fn_TongHopNhuCauTheoDot (Inline TVF): Tổng hợp nhu cầu theo mặt hàng & kích cỡ so với tồn kho
CREATE OR ALTER FUNCTION dbo.fn_TongHopNhuCauTheoDot (
    @MaDotCapPhat VARCHAR(20)
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        dcp.MaDotCapPhat,
        dcp.TenDot,
        dcp.MaKho,
        ct.MaQuanTrang,
        qt.TenQuanTrang,
        qt.DonViTinh,
        CASE WHEN qt.CoKichCo = 0 THEN 'KC_KAD' ELSE ISNULL(ts.MaKichCo, 'CHUA_CO_KC') END AS MaKichCo,
        ISNULL(kc.TenKichCo, N'Chưa khai báo kích cỡ') AS TenKichCo,
        SUM(ct.SoLuong) AS TongDeNghi,
        dbo.fn_KiemTraTonKhoKhaDung(
            dcp.MaKho,
            ct.MaQuanTrang,
            CASE WHEN qt.CoKichCo = 0 THEN 'KC_KAD' ELSE ISNULL(ts.MaKichCo, 'CHUA_CO_KC') END
        ) AS TonKhoHienHanh,
        dbo.fn_KiemTraTonKhoKhaDung(
            dcp.MaKho,
            ct.MaQuanTrang,
            CASE WHEN qt.CoKichCo = 0 THEN 'KC_KAD' ELSE ISNULL(ts.MaKichCo, 'CHUA_CO_KC') END
        ) - SUM(ct.SoLuong) AS ChenhLechDapUng
    FROM dbo.DotCapPhat dcp
    INNER JOIN dbo.BaoCaoCapPhatDonVi bc
        ON bc.MaDotCapPhat = dcp.MaDotCapPhat
       AND bc.TrangThai IN (N'Đã gửi', N'Đã chốt', N'Đã gộp vào phiếu')
    INNER JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
    INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = ct.MaQuanTrang
    LEFT JOIN dbo.ThongSoQuanNhan ts
        ON ts.MaQuanNhan = ct.MaQuanNhan AND ts.MaQuanTrang = ct.MaQuanTrang
    LEFT JOIN dbo.DM_KichCo kc
        ON kc.MaKichCo = CASE WHEN qt.CoKichCo = 0 THEN 'KC_KAD' ELSE ts.MaKichCo END
    WHERE dcp.MaDotCapPhat = @MaDotCapPhat
    GROUP BY
        dcp.MaDotCapPhat, dcp.TenDot, dcp.MaKho,
        ct.MaQuanTrang, qt.TenQuanTrang, qt.DonViTinh, qt.CoKichCo,
        ts.MaKichCo, kc.TenKichCo
);
GO

-- 9. fn_TheoDoiThucNhanTheoPhieuXuat (Inline TVF): Đối chiếu phân bổ và thực nhận trên 01 phiếu xuất
CREATE OR ALTER FUNCTION dbo.fn_TheoDoiThucNhanTheoPhieuXuat (
    @MaPhieuXuat VARCHAR(20)
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        px.MaPhieuXuat,
        px.TrangThai AS TrangThaiPhieuXuat,
        pb.MaQuanNhan,
        qn.HoTen,
        qn.MaDonVi,
        pb.MaQuanTrang,
        qt.TenQuanTrang,
        pb.MaKichCo,
        kc.TenKichCo,
        pb.SoLuong AS SoLuongPhanBo,
        ISNULL(SUM(cp.SoLuong), 0) AS SoLuongThucNhan,
        pb.SoLuong - ISNULL(SUM(cp.SoLuong), 0) AS ConThieu,
        CASE
            WHEN ISNULL(SUM(cp.SoLuong), 0) = 0 THEN N'Chưa nhận'
            WHEN ISNULL(SUM(cp.SoLuong), 0) < pb.SoLuong THEN N'Nhận một phần'
            ELSE N'Đã nhận đủ'
        END AS TinhTrangNhan
    FROM dbo.PhieuXuatKho px
    INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb ON pb.MaPhieuXuat = px.MaPhieuXuat
    INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = pb.MaQuanNhan
    INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = pb.MaQuanTrang
    INNER JOIN dbo.DM_KichCo kc ON kc.MaKichCo = pb.MaKichCo
    LEFT JOIN dbo.CapPhatCaNhan cp
        ON cp.MaPhieuXuat = pb.MaPhieuXuat
       AND cp.MaQuanTrang = pb.MaQuanTrang
       AND cp.MaQuanNhan  = pb.MaQuanNhan
    WHERE px.MaPhieuXuat = @MaPhieuXuat
    GROUP BY
        px.MaPhieuXuat, px.TrangThai, pb.MaQuanNhan, qn.HoTen, qn.MaDonVi,
        pb.MaQuanTrang, qt.TenQuanTrang, pb.MaKichCo, kc.TenKichCo, pb.SoLuong
);
GO

-- 10. fn_BaoCaoTyLeDapUngDonVi (Multi-Statement TVF): Thống kê tỷ lệ đáp ứng tiêu chuẩn theo đại đội
CREATE OR ALTER FUNCTION dbo.fn_BaoCaoTyLeDapUngDonVi (
    @MaDonVi     VARCHAR(20) = NULL,
    @NgayTraCuu  DATE = NULL
)
RETURNS @KetQua TABLE (
    MaDonVi              VARCHAR(20)   NOT NULL,
    TenDonVi             NVARCHAR(150) NOT NULL,
    SoQuanNhanCongTac    INT           NOT NULL,
    TongDinhMuc          INT           NOT NULL,
    TongDaNhanConHieuLuc INT           NOT NULL,
    TongConThieu         INT           NOT NULL,
    TyLeDapUngPct        DECIMAL(5,2)  NOT NULL
)
AS
BEGIN
    DECLARE @Ngay DATE = ISNULL(@NgayTraCuu, CAST(SYSDATETIME() AS DATE));

    ;WITH ThongKeChiTiet AS (
        SELECT
            dv.MaDonVi,
            dv.TenDonVi,
            qn.MaQuanNhan,
            tc.SoLuongDinhMuc,
            dbo.fn_TinhSoLuongDaNhanConHieuLuc(qn.MaQuanNhan, tc.MaQuanTrang, @Ngay) AS DaNhan,
            dbo.fn_TinhSoLuongConDuocCap(qn.MaQuanNhan, tc.MaQuanTrang, @Ngay) AS ConThieu
        FROM dbo.DonVi dv
        LEFT JOIN dbo.QuanNhan qn
            ON qn.MaDonVi = dv.MaDonVi AND qn.TrangThai = N'Đang công tác'
        LEFT JOIN dbo.TieuChuanCapPhat tc
            ON tc.DoiTuong = qn.DoiTuong
        WHERE dv.CapDonVi = N'Đại đội'
          AND (@MaDonVi IS NULL OR dv.MaDonVi = @MaDonVi)
    )
    INSERT INTO @KetQua (
        MaDonVi, TenDonVi, SoQuanNhanCongTac,
        TongDinhMuc, TongDaNhanConHieuLuc, TongConThieu, TyLeDapUngPct
    )
    SELECT
        MaDonVi,
        TenDonVi,
        COUNT(DISTINCT MaQuanNhan) AS SoQuanNhanCongTac,
        ISNULL(SUM(SoLuongDinhMuc), 0) AS TongDinhMuc,
        ISNULL(SUM(CASE WHEN DaNhan > SoLuongDinhMuc THEN SoLuongDinhMuc ELSE DaNhan END), 0) AS TongDaNhanConHieuLuc,
        ISNULL(SUM(ConThieu), 0) AS TongConThieu,
        CASE
            WHEN ISNULL(SUM(SoLuongDinhMuc), 0) = 0 THEN CAST(0.00 AS DECIMAL(5,2))
            ELSE CAST(
                100.0 * ISNULL(SUM(CASE WHEN DaNhan > SoLuongDinhMuc THEN SoLuongDinhMuc ELSE DaNhan END), 0)
                / SUM(SoLuongDinhMuc)
                AS DECIMAL(5,2)
            )
        END AS TyLeDapUngPct
    FROM ThongKeChiTiet
    GROUP BY MaDonVi, TenDonVi
    ORDER BY MaDonVi;

    RETURN;
END;
GO

/* Cấp quyền sử dụng Functions cho các DB Role nếu đã được tạo */
IF DATABASE_PRINCIPAL_ID(N'rl_CanBoQuanNhu') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.fn_LayKichCoHienHanh           TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.fn_TinhHanSuDung                TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.fn_TinhSoLuongDaNhanConHieuLuc  TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.fn_TinhSoLuongConDuocCap        TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.fn_KiemTraTonKhoKhaDung         TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.fn_DanhGiaTrangThaiTieuChuan    TO rl_CanBoQuanNhu;
    GRANT SELECT  ON dbo.fn_BangDoiChieuTieuChuanQuanNhan TO rl_CanBoQuanNhu;
    GRANT SELECT  ON dbo.fn_TongHopNhuCauTheoDot         TO rl_CanBoQuanNhu;
    GRANT SELECT  ON dbo.fn_TheoDoiThucNhanTheoPhieuXuat TO rl_CanBoQuanNhu;
    GRANT SELECT  ON dbo.fn_BaoCaoTyLeDapUngDonVi        TO rl_CanBoQuanNhu;
END;

IF DATABASE_PRINCIPAL_ID(N'rl_CanBoDaiDoi') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.fn_LayKichCoHienHanh           TO rl_CanBoDaiDoi;
    GRANT EXECUTE ON dbo.fn_TinhHanSuDung                TO rl_CanBoDaiDoi;
    GRANT EXECUTE ON dbo.fn_TinhSoLuongDaNhanConHieuLuc  TO rl_CanBoDaiDoi;
    GRANT EXECUTE ON dbo.fn_TinhSoLuongConDuocCap        TO rl_CanBoDaiDoi;
    GRANT EXECUTE ON dbo.fn_DanhGiaTrangThaiTieuChuan    TO rl_CanBoDaiDoi;
    GRANT SELECT  ON dbo.fn_BangDoiChieuTieuChuanQuanNhan TO rl_CanBoDaiDoi;
    GRANT SELECT  ON dbo.fn_BaoCaoTyLeDapUngDonVi        TO rl_CanBoDaiDoi;
END;

IF DATABASE_PRINCIPAL_ID(N'rl_PheDuyet') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.fn_KiemTraTonKhoKhaDung         TO rl_PheDuyet;
    GRANT SELECT  ON dbo.fn_TongHopNhuCauTheoDot         TO rl_PheDuyet;
    GRANT SELECT  ON dbo.fn_TheoDoiThucNhanTheoPhieuXuat TO rl_PheDuyet;
    GRANT SELECT  ON dbo.fn_BaoCaoTyLeDapUngDonVi        TO rl_PheDuyet;
END;

IF DATABASE_PRINCIPAL_ID(N'rl_ThuKho') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.fn_LayKichCoHienHanh           TO rl_ThuKho;
    GRANT EXECUTE ON dbo.fn_KiemTraTonKhoKhaDung         TO rl_ThuKho;
    GRANT SELECT  ON dbo.fn_TongHopNhuCauTheoDot         TO rl_ThuKho;
    GRANT SELECT  ON dbo.fn_TheoDoiThucNhanTheoPhieuXuat TO rl_ThuKho;
END;
GO

PRINT N'[OK] Đã tạo thành công 10 Functions nghiệp vụ (6 Scalar Functions + 4 Table-Valued Functions).';
GO
