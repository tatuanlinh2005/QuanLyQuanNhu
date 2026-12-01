/* 5 CURSOR NGHIỆP VỤ */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE QuanLyQuanTrang;
GO

/* ============================================================================
   1. sp_Cur_DeXuatBaoCaoNhuCauDonVi
      Nghiệp vụ: Duyệt từng quân nhân thuộc đại đội x mặt hàng của đợt để tính
      số lượng đề nghị theo tiêu chuẩn còn được cấp & kiểm tra thông số kích cỡ.
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_Cur_DeXuatBaoCaoNhuCauDonVi
    @MaBaoCao     VARCHAR(20),
    @MaDotCapPhat VARCHAR(20),
    @MaDonVi      VARCHAR(20),
    @NgayTraCuu   DATE = NULL,
    @GhiDeChiTiet BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Ngay DATE = ISNULL(@NgayTraCuu, CAST(SYSDATETIME() AS DATE));
    DECLARE @TrangThaiBC NVARCHAR(30);
    DECLARE @MaQuanNhan VARCHAR(20);
    DECLARE @HoTen NVARCHAR(100);
    DECLARE @MaQuanTrang VARCHAR(20);
    DECLARE @TenQuanTrang NVARCHAR(150);
    DECLARE @CoKichCo BIT;
    DECLARE @ConDuocCap INT;
    DECLARE @MaKichCo VARCHAR(20);
    DECLARE @GhiChu NVARCHAR(255);

    CREATE TABLE #DeXuatKetQua (
        MaBaoCao      VARCHAR(20)   NOT NULL,
        MaQuanNhan    VARCHAR(20)   NOT NULL,
        HoTen         NVARCHAR(100) NOT NULL,
        MaQuanTrang   VARCHAR(20)   NOT NULL,
        TenQuanTrang  NVARCHAR(150) NOT NULL,
        MaKichCo      VARCHAR(20)   NULL,
        SoLuongDeXuat INT           NOT NULL,
        TrangThaiXuLy NVARCHAR(200) NOT NULL
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.DotCapPhat_DonVi
            WHERE MaDotCapPhat = @MaDotCapPhat AND MaDonVi = @MaDonVi
        )
            THROW 50201, N'Đại đội chưa được đăng ký tham gia đợt cấp phát này.', 1;

        SELECT @TrangThaiBC = TrangThai
        FROM dbo.BaoCaoCapPhatDonVi WITH (UPDLOCK, HOLDLOCK)
        WHERE MaBaoCao = @MaBaoCao;

        IF @TrangThaiBC IS NULL
        BEGIN
            INSERT INTO dbo.BaoCaoCapPhatDonVi (MaBaoCao, MaDotCapPhat, MaDonVi, TrangThai)
            VALUES (@MaBaoCao, @MaDotCapPhat, @MaDonVi, N'Đang lập');
        END
        ELSE IF @TrangThaiBC NOT IN (N'Đang lập', N'Yêu cầu sửa')
        BEGIN
            ;THROW 50202, N'Báo cáo không ở trạng thái Đang lập hoặc Yêu cầu sửa, không thể tự động đề xuất.', 1;
        END
        ELSE IF @GhiDeChiTiet = 1
        BEGIN
            DELETE FROM dbo.ChiTietBaoCaoCapPhat WHERE MaBaoCao = @MaBaoCao;
        END

        DECLARE cur_DeXuat CURSOR LOCAL FAST_FORWARD FOR
            SELECT
                qn.MaQuanNhan,
                qn.HoTen,
                dq.MaQuanTrang,
                qt.TenQuanTrang,
                qt.CoKichCo
            FROM dbo.QuanNhan qn
            INNER JOIN dbo.DotCapPhat_QuanTrang dq ON dq.MaDotCapPhat = @MaDotCapPhat
            INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = dq.MaQuanTrang
            WHERE qn.MaDonVi = @MaDonVi
              AND qn.TrangThai = N'Đang công tác'
              AND qt.TrangThai = N'Đang sử dụng'
            ORDER BY qn.MaQuanNhan, dq.MaQuanTrang;

        OPEN cur_DeXuat;
        FETCH NEXT FROM cur_DeXuat INTO @MaQuanNhan, @HoTen, @MaQuanTrang, @TenQuanTrang, @CoKichCo;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @ConDuocCap = dbo.fn_TinhSoLuongConDuocCap(@MaQuanNhan, @MaQuanTrang, @Ngay);
            SET @MaKichCo = dbo.fn_LayKichCoHienHanh(@MaQuanNhan, @MaQuanTrang);

            IF @ConDuocCap > 0
            BEGIN
                IF NOT EXISTS (
                    SELECT 1
                    FROM dbo.ChiTietBaoCaoCapPhat
                    WHERE MaBaoCao = @MaBaoCao
                      AND MaQuanNhan = @MaQuanNhan
                      AND MaQuanTrang = @MaQuanTrang
                )
                BEGIN
                    INSERT INTO dbo.ChiTietBaoCaoCapPhat (MaBaoCao, MaQuanNhan, MaQuanTrang, SoLuong)
                    VALUES (@MaBaoCao, @MaQuanNhan, @MaQuanTrang, @ConDuocCap);
                END

                SET @GhiChu = CASE
                                  WHEN @CoKichCo = 1 AND @MaKichCo IS NULL
                                      THEN N'Đã đề xuất (Cảnh báo: quân nhân chưa khai báo kích cỡ)'
                                  ELSE N'Đã đề xuất hợp lệ'
                              END;

                INSERT INTO #DeXuatKetQua (
                    MaBaoCao, MaQuanNhan, HoTen, MaQuanTrang, TenQuanTrang,
                    MaKichCo, SoLuongDeXuat, TrangThaiXuLy
                )
                VALUES (
                    @MaBaoCao, @MaQuanNhan, @HoTen, @MaQuanTrang, @TenQuanTrang,
                    @MaKichCo, @ConDuocCap, @GhiChu
                );
            END

            FETCH NEXT FROM cur_DeXuat INTO @MaQuanNhan, @HoTen, @MaQuanTrang, @TenQuanTrang, @CoKichCo;
        END

        CLOSE cur_DeXuat;
        DEALLOCATE cur_DeXuat;

        COMMIT TRANSACTION;

        SELECT * FROM #DeXuatKetQua ORDER BY MaQuanNhan, MaQuanTrang;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur_DeXuat') >= 0 CLOSE cur_DeXuat;
        IF CURSOR_STATUS('local', 'cur_DeXuat') >= -1 DEALLOCATE cur_DeXuat;
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* ============================================================================
   2. sp_Cur_PhanBoXuatKhoTheoTonKho
      Nghiệp vụ: Khi tồn kho theo kích cỡ có thể thấp hơn nhu cầu đã chốt của đợt,
      duyệt tuần tự các đề nghị theo thứ tự ưu tiên đối tượng để phân bổ tối đa
      theo tồn kho khả dụng (không âm tồn) và lập PhieuXuatKho (Nháp).
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_Cur_PhanBoXuatKhoTheoTonKho
    @MaPhieuXuat   VARCHAR(20),
    @MaDotCapPhat  VARCHAR(20),
    @NguoiLap      VARCHAR(20),
    @MaDonViNhan   VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @MaKho VARCHAR(20);
    DECLARE @TrangThaiDot NVARCHAR(30);
    DECLARE @MaQuanNhan VARCHAR(20);
    DECLARE @MaQuanTrang VARCHAR(20);
    DECLARE @MaKichCo VARCHAR(20);
    DECLARE @SoLuongDeNghi INT;
    DECLARE @TonHienCo INT;
    DECLARE @SoLuongCap INT;
    DECLARE @ErrMsg NVARCHAR(500);

    CREATE TABLE #TonTam (
        MaQuanTrang VARCHAR(20) NOT NULL,
        MaKichCo    VARCHAR(20) NOT NULL,
        TonConLai   INT         NOT NULL,
        PRIMARY KEY (MaQuanTrang, MaKichCo)
    );

    CREATE TABLE #PhanBoTam (
        MaQuanNhan     VARCHAR(20) NOT NULL,
        MaQuanTrang    VARCHAR(20) NOT NULL,
        MaKichCo       VARCHAR(20) NOT NULL,
        SoLuongDeNghi  INT         NOT NULL,
        SoLuongCap     INT         NOT NULL,
        ConThieuDoTon  INT         NOT NULL,
        PRIMARY KEY (MaQuanNhan, MaQuanTrang)
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @MaKho = MaKho, @TrangThaiDot = TrangThai
        FROM dbo.DotCapPhat WITH (UPDLOCK, HOLDLOCK)
        WHERE MaDotCapPhat = @MaDotCapPhat;

        IF @TrangThaiDot IS NULL
            THROW 50210, N'Không tìm thấy đợt cấp phát.', 1;

        IF @TrangThaiDot NOT IN (N'Đã chốt nhu cầu', N'Đang cấp phát')
            THROW 50211, N'Đợt cấp phát phải ở trạng thái Đã chốt nhu cầu hoặc Đang cấp phát.', 1;

        IF EXISTS (SELECT 1 FROM dbo.PhieuXuatKho WHERE MaPhieuXuat = @MaPhieuXuat)
            THROW 50212, N'Mã phiếu xuất đã tồn tại.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.BaoCaoCapPhatDonVi
            WHERE MaDotCapPhat = @MaDotCapPhat
              AND TrangThai = N'Đã chốt'
              AND (@MaDonViNhan IS NULL OR MaDonVi = @MaDonViNhan)
        )
            THROW 50213, N'Không có báo cáo Đã chốt phù hợp để phân bổ xuất kho.', 1;

        SELECT TOP 1
            @ErrMsg = CONCAT(N'Quân nhân ', ct.MaQuanNhan, N' thiếu thông số kích cỡ cho ', ct.MaQuanTrang, N'.')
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
            THROW 50214, @ErrMsg, 1;

        -- Khởi tạo bảng tạm theo dõi tồn khả dụng (tồn hiện hành trừ các phiếu chưa xuất của kho)
        INSERT INTO #TonTam (MaQuanTrang, MaKichCo, TonConLai)
        SELECT
            tk.MaQuanTrang,
            tk.MaKichCo,
            CASE
                WHEN tk.SoLuong - ISNULL(giuCho.DangGiuCho, 0) > 0
                    THEN tk.SoLuong - ISNULL(giuCho.DangGiuCho, 0)
                ELSE 0
            END
        FROM dbo.TonKho tk
        OUTER APPLY (
            SELECT SUM(pb.SoLuong) AS DangGiuCho
            FROM dbo.PhieuXuatKho px
            INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb ON pb.MaPhieuXuat = px.MaPhieuXuat
            WHERE px.MaKho = tk.MaKho
              AND px.TrangThai IN (N'Nháp', N'Chờ duyệt', N'Đã duyệt')
              AND pb.MaQuanTrang = tk.MaQuanTrang
              AND pb.MaKichCo = tk.MaKichCo
        ) giuCho
        WHERE tk.MaKho = @MaKho;

        DECLARE cur_PhanBo CURSOR LOCAL FAST_FORWARD FOR
            SELECT
                ct.MaQuanNhan,
                ct.MaQuanTrang,
                CASE WHEN qt.CoKichCo = 0 THEN 'KC_KAD' ELSE ts.MaKichCo END AS MaKichCo,
                ct.SoLuong AS SoLuongDeNghi
            FROM dbo.BaoCaoCapPhatDonVi bc
            INNER JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
            INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = ct.MaQuanNhan
            INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = ct.MaQuanTrang
            LEFT JOIN dbo.ThongSoQuanNhan ts
                ON ts.MaQuanNhan = ct.MaQuanNhan AND ts.MaQuanTrang = ct.MaQuanTrang
            WHERE bc.MaDotCapPhat = @MaDotCapPhat
              AND bc.TrangThai = N'Đã chốt'
              AND (@MaDonViNhan IS NULL OR bc.MaDonVi = @MaDonViNhan)
            ORDER BY
                CASE qn.DoiTuong
                    WHEN N'Hạ sĩ quan - Binh sĩ' THEN 1
                    WHEN N'Học viên' THEN 2
                    WHEN N'Quân nhân chuyên nghiệp' THEN 3
                    ELSE 4
                END,
                bc.NgayGui,
                ct.MaQuanNhan,
                ct.MaQuanTrang;

        OPEN cur_PhanBo;
        FETCH NEXT FROM cur_PhanBo INTO @MaQuanNhan, @MaQuanTrang, @MaKichCo, @SoLuongDeNghi;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SELECT @TonHienCo = TonConLai
            FROM #TonTam
            WHERE MaQuanTrang = @MaQuanTrang AND MaKichCo = @MaKichCo;

            SET @TonHienCo = ISNULL(@TonHienCo, 0);
            SET @SoLuongCap = CASE
                                  WHEN @TonHienCo >= @SoLuongDeNghi THEN @SoLuongDeNghi
                                  WHEN @TonHienCo > 0 THEN @TonHienCo
                                  ELSE 0
                              END;

            IF @SoLuongCap > 0
            BEGIN
                UPDATE #TonTam
                SET TonConLai = TonConLai - @SoLuongCap
                WHERE MaQuanTrang = @MaQuanTrang AND MaKichCo = @MaKichCo;
            END

            INSERT INTO #PhanBoTam (MaQuanNhan, MaQuanTrang, MaKichCo, SoLuongDeNghi, SoLuongCap, ConThieuDoTon)
            VALUES (@MaQuanNhan, @MaQuanTrang, @MaKichCo, @SoLuongDeNghi, @SoLuongCap, @SoLuongDeNghi - @SoLuongCap);

            FETCH NEXT FROM cur_PhanBo INTO @MaQuanNhan, @MaQuanTrang, @MaKichCo, @SoLuongDeNghi;
        END

        CLOSE cur_PhanBo;
        DEALLOCATE cur_PhanBo;

        IF NOT EXISTS (SELECT 1 FROM #PhanBoTam WHERE SoLuongCap > 0)
            THROW 50215, N'Tồn kho khả dụng bằng 0 cho toàn bộ mặt hàng được đề nghị, không thể lập phiếu xuất.', 1;

        INSERT INTO dbo.PhieuXuatKho (MaPhieuXuat, MaKho, MaDotCapPhat, MaDonViNhan, NguoiLap, LoaiXuat, TrangThai)
        VALUES (@MaPhieuXuat, @MaKho, @MaDotCapPhat, @MaDonViNhan, @NguoiLap, N'Theo đợt', N'Nháp');

        INSERT INTO dbo.ChiTietPhieuXuat (MaPhieuXuat, MaQuanTrang, SoLuong)
        SELECT @MaPhieuXuat, MaQuanTrang, SUM(SoLuongCap)
        FROM #PhanBoTam
        WHERE SoLuongCap > 0
        GROUP BY MaQuanTrang;

        INSERT INTO dbo.ChiTietPhieuXuat_QuanNhan (MaPhieuXuat, MaQuanTrang, MaQuanNhan, MaKichCo, SoLuong)
        SELECT @MaPhieuXuat, MaQuanTrang, MaQuanNhan, MaKichCo, SoLuongCap
        FROM #PhanBoTam
        WHERE SoLuongCap > 0;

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

        SELECT
            @MaPhieuXuat AS MaPhieuXuatTaoMoi,
            pb.MaQuanNhan,
            qn.HoTen,
            qn.DoiTuong,
            pb.MaQuanTrang,
            qt.TenQuanTrang,
            pb.MaKichCo,
            pb.SoLuongDeNghi,
            pb.SoLuongCap,
            pb.ConThieuDoTon
        FROM #PhanBoTam pb
        INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = pb.MaQuanNhan
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = pb.MaQuanTrang
        ORDER BY pb.ConThieuDoTon DESC, pb.MaQuanTrang, pb.MaQuanNhan;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur_PhanBo') >= 0 CLOSE cur_PhanBo;
        IF CURSOR_STATUS('local', 'cur_PhanBo') >= -1 DEALLOCATE cur_PhanBo;
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'QLQT_AllowDocTransition', @value = NULL;
        THROW;
    END CATCH
END;
GO

/* ============================================================================
   3. sp_Cur_CapNhatTrangThaiHetHanQuanTrang
      Nghiệp vụ: Dùng LOCAL STATIC CURSOR quét CapPhatCaNhan đang sử dụng, tự động
      chuyển sang Hết hạn nếu HanSuDung <= @NgayKiemTra và cảnh báo quân trang sắp hết hạn.
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_Cur_CapNhatTrangThaiHetHanQuanTrang
    @NgayKiemTra     DATE = NULL,
    @SoNgayCanhBao   INT  = 30
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Ngay DATE = ISNULL(@NgayKiemTra, CAST(SYSDATETIME() AS DATE));
    DECLARE @NgayCanhBao DATE = DATEADD(DAY, @SoNgayCanhBao, @Ngay);
    DECLARE @MaCapPhat VARCHAR(20);
    DECLARE @MaQuanNhan VARCHAR(20);
    DECLARE @MaQuanTrang VARCHAR(20);
    DECLARE @HanSuDung DATE;

    CREATE TABLE #KetQuaKiemTraHan (
        MaCapPhat       VARCHAR(20)  NOT NULL,
        MaQuanNhan      VARCHAR(20)  NOT NULL,
        MaQuanTrang     VARCHAR(20)  NOT NULL,
        HanSuDung       DATE         NOT NULL,
        TrangThaiMoi    NVARCHAR(30) NOT NULL,
        PhanLoaiHan     NVARCHAR(50) NOT NULL
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE cur_HetHan CURSOR LOCAL STATIC FOR
            SELECT MaCapPhat, MaQuanNhan, MaQuanTrang, HanSuDung
            FROM dbo.CapPhatCaNhan
            WHERE TrangThaiSuDung = N'Đang sử dụng'
              AND HanSuDung <= @NgayCanhBao
            ORDER BY HanSuDung ASC, MaCapPhat ASC;

        OPEN cur_HetHan;
        FETCH NEXT FROM cur_HetHan INTO @MaCapPhat, @MaQuanNhan, @MaQuanTrang, @HanSuDung;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            IF @HanSuDung <= @Ngay
            BEGIN
                UPDATE dbo.CapPhatCaNhan
                SET TrangThaiSuDung = N'Hết hạn'
                WHERE MaCapPhat = @MaCapPhat;

                INSERT INTO #KetQuaKiemTraHan
                VALUES (@MaCapPhat, @MaQuanNhan, @MaQuanTrang, @HanSuDung, N'Hết hạn', N'Đã chuyển sang Hết hạn');
            END
            ELSE
            BEGIN
                INSERT INTO #KetQuaKiemTraHan
                VALUES (@MaCapPhat, @MaQuanNhan, @MaQuanTrang, @HanSuDung, N'Đang sử dụng', N'Sắp hết hạn (đến kỳ cấp mới)');
            END

            FETCH NEXT FROM cur_HetHan INTO @MaCapPhat, @MaQuanNhan, @MaQuanTrang, @HanSuDung;
        END

        CLOSE cur_HetHan;
        DEALLOCATE cur_HetHan;

        COMMIT TRANSACTION;

        SELECT
            k.MaCapPhat,
            k.MaQuanNhan,
            qn.HoTen,
            k.MaQuanTrang,
            qt.TenQuanTrang,
            k.HanSuDung,
            k.TrangThaiMoi,
            k.PhanLoaiHan
        FROM #KetQuaKiemTraHan k
        INNER JOIN dbo.QuanNhan qn ON qn.MaQuanNhan = k.MaQuanNhan
        INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = k.MaQuanTrang
        ORDER BY k.HanSuDung, k.MaCapPhat;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur_HetHan') >= 0 CLOSE cur_HetHan;
        IF CURSOR_STATUS('local', 'cur_HetHan') >= -1 DEALLOCATE cur_HetHan;
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* ============================================================================
   4. sp_Cur_GhiNhanThucNhanHangLoatTheoPhieu
      Nghiệp vụ: Duyệt các dòng ChiTietPhieuXuat_QuanNhan chưa nhận đủ trên 01 phiếu
      Đã xuất kho, sinh mã MaCapPhat nối tiếp và gọi sp_GhiNhanCapPhatCaNhan.
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_Cur_GhiNhanThucNhanHangLoatTheoPhieu
    @MaPhieuXuat  VARCHAR(20),
    @NgayNhan     DATE = NULL,
    @TienToMaCP   VARCHAR(10) = 'CP'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Ngay DATE = ISNULL(@NgayNhan, CAST(SYSDATETIME() AS DATE));
    DECLARE @TrangThaiPX NVARCHAR(30);
    DECLARE @MaQuanTrang VARCHAR(20);
    DECLARE @MaQuanNhan VARCHAR(20);
    DECLARE @ConThieu INT;
    DECLARE @MaxSeq INT;
    DECLARE @MaCapPhatMoi VARCHAR(20);

    CREATE TABLE #DanhSachDaGhiNhan (
        MaCapPhat    VARCHAR(20) NOT NULL,
        MaPhieuXuat  VARCHAR(20) NOT NULL,
        MaQuanTrang  VARCHAR(20) NOT NULL,
        MaQuanNhan   VARCHAR(20) NOT NULL,
        SoLuongNhan  INT         NOT NULL,
        NgayNhan     DATE        NOT NULL
    );

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThaiPX = TrangThai
        FROM dbo.PhieuXuatKho WITH (UPDLOCK, HOLDLOCK)
        WHERE MaPhieuXuat = @MaPhieuXuat;

        IF @TrangThaiPX IS NULL
            THROW 50220, N'Không tìm thấy phiếu xuất kho.', 1;

        IF @TrangThaiPX <> N'Đã xuất kho'
            THROW 50221, N'Chỉ được ghi nhận thực nhận hàng loạt khi phiếu xuất ở trạng thái Đã xuất kho.', 1;

        SELECT @MaxSeq = ISNULL(MAX(TRY_CAST(SUBSTRING(MaCapPhat, LEN(@TienToMaCP) + 1, 20) AS INT)), 0)
        FROM dbo.CapPhatCaNhan WITH (UPDLOCK, HOLDLOCK)
        WHERE MaCapPhat LIKE @TienToMaCP + '[0-9]%';

        DECLARE cur_ThucNhan CURSOR LOCAL FAST_FORWARD FOR
            SELECT
                pb.MaQuanTrang,
                pb.MaQuanNhan,
                pb.SoLuong - ISNULL(SUM(cp.SoLuong), 0) AS ConThieu
            FROM dbo.ChiTietPhieuXuat_QuanNhan pb
            LEFT JOIN dbo.CapPhatCaNhan cp
                ON cp.MaPhieuXuat = pb.MaPhieuXuat
               AND cp.MaQuanTrang = pb.MaQuanTrang
               AND cp.MaQuanNhan  = pb.MaQuanNhan
            WHERE pb.MaPhieuXuat = @MaPhieuXuat
            GROUP BY pb.MaQuanTrang, pb.MaQuanNhan, pb.SoLuong
            HAVING pb.SoLuong - ISNULL(SUM(cp.SoLuong), 0) > 0
            ORDER BY pb.MaQuanNhan, pb.MaQuanTrang;

        OPEN cur_ThucNhan;
        FETCH NEXT FROM cur_ThucNhan INTO @MaQuanTrang, @MaQuanNhan, @ConThieu;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @MaxSeq = @MaxSeq + 1;
            SET @MaCapPhatMoi = CONCAT(@TienToMaCP, RIGHT('0000' + CAST(@MaxSeq AS VARCHAR(10)), 4));

            WHILE EXISTS (SELECT 1 FROM dbo.CapPhatCaNhan WHERE MaCapPhat = @MaCapPhatMoi)
            BEGIN
                SET @MaxSeq = @MaxSeq + 1;
                SET @MaCapPhatMoi = CONCAT(@TienToMaCP, RIGHT('0000' + CAST(@MaxSeq AS VARCHAR(10)), 4));
            END

            EXEC dbo.sp_GhiNhanCapPhatCaNhan
                @MaCapPhat   = @MaCapPhatMoi,
                @MaPhieuXuat = @MaPhieuXuat,
                @MaQuanTrang = @MaQuanTrang,
                @MaQuanNhan  = @MaQuanNhan,
                @SoLuong     = @ConThieu,
                @NgayNhan    = @Ngay;

            INSERT INTO #DanhSachDaGhiNhan
            VALUES (@MaCapPhatMoi, @MaPhieuXuat, @MaQuanTrang, @MaQuanNhan, @ConThieu, @Ngay);

            FETCH NEXT FROM cur_ThucNhan INTO @MaQuanTrang, @MaQuanNhan, @ConThieu;
        END

        CLOSE cur_ThucNhan;
        DEALLOCATE cur_ThucNhan;

        COMMIT TRANSACTION;

        SELECT * FROM #DanhSachDaGhiNhan ORDER BY MaCapPhat;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur_ThucNhan') >= 0 CLOSE cur_ThucNhan;
        IF CURSOR_STATUS('local', 'cur_ThucNhan') >= -1 DEALLOCATE cur_ThucNhan;
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* ============================================================================
   5. sp_Cur_InTongHopTrangThaiDotCapPhat
      Nghiệp vụ: Cursor lồng nhau (Outer: DotCapPhat; Inner: Đại đội & Mặt hàng)
      in nhật ký tiến độ kiểm soát và trả về bảng tổng hợp tiến độ từng đợt.
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_Cur_InTongHopTrangThaiDotCapPhat
    @MaDotCapPhat VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MaDot VARCHAR(20);
    DECLARE @TenDot NVARCHAR(150);
    DECLARE @LoaiDot NVARCHAR(50);
    DECLARE @TrangThaiDot NVARCHAR(30);
    DECLARE @HanTongHop DATE;
    DECLARE @NgayHen DATE;

    DECLARE @MaDonVi VARCHAR(20);
    DECLARE @TenDonVi NVARCHAR(150);
    DECLARE @TrangThaiBC NVARCHAR(50);
    DECLARE @TongDeNghiDV INT;

    DECLARE @MaQuanTrang VARCHAR(20);
    DECLARE @TenQuanTrang NVARCHAR(150);
    DECLARE @NhuCauChot INT;
    DECLARE @TongXuat INT;
    DECLARE @TongThucNhan INT;

    CREATE TABLE #BaoCaoTienDo (
        MaDotCapPhat      VARCHAR(20)   NOT NULL,
        TenDot            NVARCHAR(150) NOT NULL,
        TrangThaiDot      NVARCHAR(30)  NOT NULL,
        SoDaiDoiThamGia   INT           NOT NULL,
        SoDaiDoiDaGui     INT           NOT NULL,
        SoMatHangTrongDot INT           NOT NULL,
        TongNhuCauChot    INT           NOT NULL,
        TongDaXuatKho     INT           NOT NULL,
        TongThucNhan      INT           NOT NULL
    );

    BEGIN TRY
        DECLARE cur_Dot CURSOR LOCAL FAST_FORWARD FOR
            SELECT MaDotCapPhat, TenDot, LoaiDot, TrangThai, HanTongHop, NgayHenCapPhat
            FROM dbo.DotCapPhat
            WHERE @MaDotCapPhat IS NULL OR MaDotCapPhat = @MaDotCapPhat
            ORDER BY NgayTao, MaDotCapPhat;

        OPEN cur_Dot;
        FETCH NEXT FROM cur_Dot INTO @MaDot, @TenDot, @LoaiDot, @TrangThaiDot, @HanTongHop, @NgayHen;

        WHILE @@FETCH_STATUS = 0
        BEGIN
            PRINT N'======================================================================';
            PRINT CONCAT(N'[ĐỢT ', @MaDot, N'] ', @TenDot, N' | Loại: ', @LoaiDot, N' | Trạng thái: ', @TrangThaiDot);
            PRINT CONCAT(N'  Hạn tổng hợp: ', CONVERT(NVARCHAR(10), @HanTongHop, 23),
                         N' | Ngày hẹn cấp phát: ', CONVERT(NVARCHAR(10), @NgayHen, 23));

            DECLARE @SoDV INT = 0;
            DECLARE @SoDVDaGui INT = 0;
            DECLARE @SoQT INT = 0;
            DECLARE @SumChot INT = 0;
            DECLARE @SumXuat INT = 0;
            DECLARE @SumNhan INT = 0;

            -- Cursor trong 1: Duyệt các đại đội tham gia đợt
            DECLARE cur_DaiDoi CURSOR LOCAL FAST_FORWARD FOR
                SELECT
                    dv.MaDonVi,
                    dv.TenDonVi,
                    ISNULL(bc.TrangThai, N'Chưa lập báo cáo') AS TrangThaiBC,
                    ISNULL(SUM(ct.SoLuong), 0) AS TongDeNghi
                FROM dbo.DotCapPhat_DonVi ddv
                INNER JOIN dbo.DonVi dv ON dv.MaDonVi = ddv.MaDonVi
                LEFT JOIN dbo.BaoCaoCapPhatDonVi bc
                    ON bc.MaDotCapPhat = ddv.MaDotCapPhat AND bc.MaDonVi = ddv.MaDonVi
                LEFT JOIN dbo.ChiTietBaoCaoCapPhat ct ON ct.MaBaoCao = bc.MaBaoCao
                WHERE ddv.MaDotCapPhat = @MaDot
                GROUP BY dv.MaDonVi, dv.TenDonVi, bc.TrangThai
                ORDER BY dv.MaDonVi;

            OPEN cur_DaiDoi;
            FETCH NEXT FROM cur_DaiDoi INTO @MaDonVi, @TenDonVi, @TrangThaiBC, @TongDeNghiDV;

            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @SoDV = @SoDV + 1;
                IF @TrangThaiBC IN (N'Đã gửi', N'Đã chốt', N'Đã gộp vào phiếu')
                    SET @SoDVDaGui = @SoDVDaGui + 1;

                PRINT CONCAT(N'  - Đại đội ', @MaDonVi, N' (', @TenDonVi, N'): ', @TrangThaiBC,
                             N' | Tổng đề nghị = ', @TongDeNghiDV);

                FETCH NEXT FROM cur_DaiDoi INTO @MaDonVi, @TenDonVi, @TrangThaiBC, @TongDeNghiDV;
            END

            CLOSE cur_DaiDoi;
            DEALLOCATE cur_DaiDoi;

            -- Cursor trong 2: Duyệt các mặt hàng của đợt
            DECLARE cur_MatHang CURSOR LOCAL FAST_FORWARD FOR
                SELECT
                    dq.MaQuanTrang,
                    qt.TenQuanTrang,
                    ISNULL(dq.SoLuongNhuCauChot, 0),
                    ISNULL(x.TongXuat, 0),
                    ISNULL(n.TongNhan, 0)
                FROM dbo.DotCapPhat_QuanTrang dq
                INNER JOIN dbo.DM_QuanTrang qt ON qt.MaQuanTrang = dq.MaQuanTrang
                OUTER APPLY (
                    SELECT SUM(pb.SoLuong) AS TongXuat
                    FROM dbo.PhieuXuatKho px
                    INNER JOIN dbo.ChiTietPhieuXuat_QuanNhan pb ON pb.MaPhieuXuat = px.MaPhieuXuat
                    WHERE px.MaDotCapPhat = @MaDot
                      AND px.TrangThai = N'Đã xuất kho'
                      AND pb.MaQuanTrang = dq.MaQuanTrang
                ) x
                OUTER APPLY (
                    SELECT SUM(cp.SoLuong) AS TongNhan
                    FROM dbo.PhieuXuatKho px
                    INNER JOIN dbo.CapPhatCaNhan cp ON cp.MaPhieuXuat = px.MaPhieuXuat
                    WHERE px.MaDotCapPhat = @MaDot
                      AND px.TrangThai = N'Đã xuất kho'
                      AND cp.MaQuanTrang = dq.MaQuanTrang
                ) n
                WHERE dq.MaDotCapPhat = @MaDot
                ORDER BY dq.MaQuanTrang;

            OPEN cur_MatHang;
            FETCH NEXT FROM cur_MatHang INTO @MaQuanTrang, @TenQuanTrang, @NhuCauChot, @TongXuat, @TongThucNhan;

            WHILE @@FETCH_STATUS = 0
            BEGIN
                SET @SoQT = @SoQT + 1;
                SET @SumChot = @SumChot + @NhuCauChot;
                SET @SumXuat = @SumXuat + @TongXuat;
                SET @SumNhan = @SumNhan + @TongThucNhan;

                PRINT CONCAT(N'    * ', @MaQuanTrang, N' (', @TenQuanTrang, N'): Chốt=', @NhuCauChot,
                             N', Đã xuất=', @TongXuat, N', Thực nhận=', @TongThucNhan);

                FETCH NEXT FROM cur_MatHang INTO @MaQuanTrang, @TenQuanTrang, @NhuCauChot, @TongXuat, @TongThucNhan;
            END

            CLOSE cur_MatHang;
            DEALLOCATE cur_MatHang;

            INSERT INTO #BaoCaoTienDo
            VALUES (@MaDot, @TenDot, @TrangThaiDot, @SoDV, @SoDVDaGui, @SoQT, @SumChot, @SumXuat, @SumNhan);

            FETCH NEXT FROM cur_Dot INTO @MaDot, @TenDot, @LoaiDot, @TrangThaiDot, @HanTongHop, @NgayHen;
        END

        CLOSE cur_Dot;
        DEALLOCATE cur_Dot;

        SELECT * FROM #BaoCaoTienDo ORDER BY MaDotCapPhat;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('local', 'cur_DaiDoi') >= 0 CLOSE cur_DaiDoi;
        IF CURSOR_STATUS('local', 'cur_DaiDoi') >= -1 DEALLOCATE cur_DaiDoi;
        IF CURSOR_STATUS('local', 'cur_MatHang') >= 0 CLOSE cur_MatHang;
        IF CURSOR_STATUS('local', 'cur_MatHang') >= -1 DEALLOCATE cur_MatHang;
        IF CURSOR_STATUS('local', 'cur_Dot') >= 0 CLOSE cur_Dot;
        IF CURSOR_STATUS('local', 'cur_Dot') >= -1 DEALLOCATE cur_Dot;
        THROW;
    END CATCH
END;
GO

/* Cấp quyền thực thi các thủ tục Cursor cho các DB Role nếu đã được tạo */
IF DATABASE_PRINCIPAL_ID(N'rl_CanBoQuanNhu') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.sp_Cur_DeXuatBaoCaoNhuCauDonVi          TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.sp_Cur_PhanBoXuatKhoTheoTonKho          TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.sp_Cur_CapNhatTrangThaiHetHanQuanTrang  TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.sp_Cur_GhiNhanThucNhanHangLoatTheoPhieu TO rl_CanBoQuanNhu;
    GRANT EXECUTE ON dbo.sp_Cur_InTongHopTrangThaiDotCapPhat     TO rl_CanBoQuanNhu;
END;

IF DATABASE_PRINCIPAL_ID(N'rl_CanBoDaiDoi') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.sp_Cur_DeXuatBaoCaoNhuCauDonVi          TO rl_CanBoDaiDoi;
    GRANT EXECUTE ON dbo.sp_Cur_InTongHopTrangThaiDotCapPhat     TO rl_CanBoDaiDoi;
END;

IF DATABASE_PRINCIPAL_ID(N'rl_ThuKho') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.sp_Cur_GhiNhanThucNhanHangLoatTheoPhieu TO rl_ThuKho;
    GRANT EXECUTE ON dbo.sp_Cur_InTongHopTrangThaiDotCapPhat     TO rl_ThuKho;
END;

IF DATABASE_PRINCIPAL_ID(N'rl_PheDuyet') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.sp_Cur_InTongHopTrangThaiDotCapPhat     TO rl_PheDuyet;
END;
GO

PRINT N'[OK] Đã tạo thành công 5 Stored Procedures sử dụng Cursor nghiệp vụ.';
GO
