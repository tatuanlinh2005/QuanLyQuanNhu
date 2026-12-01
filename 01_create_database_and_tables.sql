/* UPDATE 10:00 - 01/12/2026 */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE master;
GO

IF DB_ID(N'QuanLyQuanTrang') IS NOT NULL
BEGIN
    ALTER DATABASE QuanLyQuanTrang SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE QuanLyQuanTrang;
END
GO

CREATE DATABASE QuanLyQuanTrang
    COLLATE Vietnamese_CI_AS;
GO

USE QuanLyQuanTrang;
GO

/* NHÓM 1: CƠ CẤU ĐƠN VỊ, QUÂN NHÂN, VAI TRÒ VÀ NGƯỜI DÙNG */

-- 1. DonVi: Cơ cấu tiểu đoàn và các đại đội trực thuộc (quan hệ đệ quy)
CREATE TABLE dbo.DonVi (
    MaDonVi     VARCHAR(20)   NOT NULL,
    TenDonVi    NVARCHAR(150) NOT NULL,
    MaDonViCha  VARCHAR(20)   NULL,
    CapDonVi    NVARCHAR(50)  NOT NULL,
    CONSTRAINT PK_DonVi PRIMARY KEY (MaDonVi),
    CONSTRAINT UQ_DonVi_TenDonVi UNIQUE (TenDonVi),
    CONSTRAINT FK_DonVi_DonViCha FOREIGN KEY (MaDonViCha) REFERENCES dbo.DonVi (MaDonVi),
    CONSTRAINT CK_DonVi_CapDonVi CHECK (CapDonVi IN (N'Tiểu đoàn', N'Đại đội')),
    CONSTRAINT CK_DonVi_KhongTuThamChieu CHECK (MaDonViCha IS NULL OR MaDonViCha <> MaDonVi),
    CONSTRAINT CK_DonVi_CayCapDonVi CHECK (
        (CapDonVi = N'Tiểu đoàn' AND MaDonViCha IS NULL)
        OR (CapDonVi = N'Đại đội' AND MaDonViCha IS NOT NULL)
    )
);
GO

-- 2. QuanNhan: Hồ sơ quân nhân và nhóm đối tượng hưởng tiêu chuẩn
CREATE TABLE dbo.QuanNhan (
    MaQuanNhan  VARCHAR(20)   NOT NULL,
    HoTen       NVARCHAR(100) NOT NULL,
    CapBac      NVARCHAR(50)  NOT NULL,
    ChucVu      NVARCHAR(100) NULL,
    DoiTuong    NVARCHAR(50)  NOT NULL,
    MaDonVi     VARCHAR(20)   NOT NULL,
    TrangThai   NVARCHAR(30)  NOT NULL
        CONSTRAINT DF_QuanNhan_TrangThai DEFAULT N'Đang công tác',
    CONSTRAINT PK_QuanNhan PRIMARY KEY (MaQuanNhan),
    CONSTRAINT FK_QuanNhan_DonVi FOREIGN KEY (MaDonVi) REFERENCES dbo.DonVi (MaDonVi),
    CONSTRAINT CK_QuanNhan_DoiTuong CHECK (
        DoiTuong IN (N'Sĩ quan', N'Quân nhân chuyên nghiệp', N'Hạ sĩ quan - Binh sĩ', N'Học viên')
    ),
    CONSTRAINT CK_QuanNhan_TrangThai CHECK (
        TrangThai IN (N'Đang công tác', N'Chuyển đơn vị', N'Xuất ngũ')
    )
);
GO

-- 3. VaiTro: Danh mục vai trò người sử dụng cơ bản
CREATE TABLE dbo.VaiTro (
    MaVaiTro   VARCHAR(20)   NOT NULL,
    TenVaiTro  NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_VaiTro PRIMARY KEY (MaVaiTro),
    CONSTRAINT UQ_VaiTro_TenVaiTro UNIQUE (TenVaiTro)
);
GO

-- 4. NguoiDung: Tài khoản nghiệp vụ và đơn vị phụ trách
CREATE TABLE dbo.NguoiDung (
    MaNguoiDung  VARCHAR(20)   NOT NULL,
    TenDangNhap  VARCHAR(50)   NOT NULL,
    MatKhauHash  VARCHAR(128)  NOT NULL,
    HoTen        NVARCHAR(100) NOT NULL,
    MaVaiTro     VARCHAR(20)   NOT NULL,
    MaDonVi      VARCHAR(20)   NOT NULL,
    TrangThai    NVARCHAR(30)  NOT NULL
        CONSTRAINT DF_NguoiDung_TrangThai DEFAULT N'Đang hoạt động',
    CONSTRAINT PK_NguoiDung PRIMARY KEY (MaNguoiDung),
    CONSTRAINT UQ_NguoiDung_TenDangNhap UNIQUE (TenDangNhap),
    CONSTRAINT FK_NguoiDung_VaiTro FOREIGN KEY (MaVaiTro) REFERENCES dbo.VaiTro (MaVaiTro),
    CONSTRAINT FK_NguoiDung_DonVi FOREIGN KEY (MaDonVi) REFERENCES dbo.DonVi (MaDonVi),
    CONSTRAINT CK_NguoiDung_MatKhauHash CHECK (
        LEN(MatKhauHash) = 64 AND MatKhauHash NOT LIKE '%[^0-9A-Fa-f]%'
    ),
    CONSTRAINT CK_NguoiDung_TrangThai CHECK (
        TrangThai IN (N'Đang hoạt động', N'Ngừng sử dụng')
    )
);
GO

/* NHÓM 2: DANH MỤC QUÂN TRANG, KÍCH CỠ, THÔNG SỐ, TIÊU CHUẨN, NCC, KHO */

-- 5. DM_QuanTrang: Danh mục mặt hàng quân trang
CREATE TABLE dbo.DM_QuanTrang (
    MaQuanTrang   VARCHAR(20)   NOT NULL,
    TenQuanTrang  NVARCHAR(150) NOT NULL,
    ChungLoai     NVARCHAR(100) NOT NULL,
    DonViTinh     NVARCHAR(30)  NOT NULL,
    CoKichCo      BIT           NOT NULL
        CONSTRAINT DF_DM_QuanTrang_CoKichCo DEFAULT 1,
    TrangThai     NVARCHAR(30)  NOT NULL
        CONSTRAINT DF_DM_QuanTrang_TrangThai DEFAULT N'Đang sử dụng',
    CONSTRAINT PK_DM_QuanTrang PRIMARY KEY (MaQuanTrang),
    CONSTRAINT UQ_DM_QuanTrang_TenQuanTrang UNIQUE (TenQuanTrang),
    CONSTRAINT CK_DM_QuanTrang_TrangThai CHECK (
        TrangThai IN (N'Đang sử dụng', N'Ngừng sử dụng')
    )
);
GO

-- 6. DM_KichCo: Danh mục kích cỡ chuẩn (bao gồm mã quy ước KC_KAD)
CREATE TABLE dbo.DM_KichCo (
    MaKichCo    VARCHAR(20)  NOT NULL,
    TenKichCo   NVARCHAR(50) NOT NULL,
    NhomKichCo  NVARCHAR(50) NOT NULL,
    CONSTRAINT PK_DM_KichCo PRIMARY KEY (MaKichCo),
    CONSTRAINT UQ_DM_KichCo_Ten_Nhom UNIQUE (TenKichCo, NhomKichCo)
);
GO

-- 7. ThongSoQuanNhan: Kích cỡ hiện hành theo quân nhân và mặt hàng
CREATE TABLE dbo.ThongSoQuanNhan (
    MaQuanNhan   VARCHAR(20) NOT NULL,
    MaQuanTrang  VARCHAR(20) NOT NULL,
    MaKichCo     VARCHAR(20) NOT NULL,
    CONSTRAINT PK_ThongSoQuanNhan PRIMARY KEY (MaQuanNhan, MaQuanTrang),
    CONSTRAINT FK_ThongSoQuanNhan_QuanNhan FOREIGN KEY (MaQuanNhan) REFERENCES dbo.QuanNhan (MaQuanNhan),
    CONSTRAINT FK_ThongSoQuanNhan_QuanTrang FOREIGN KEY (MaQuanTrang) REFERENCES dbo.DM_QuanTrang (MaQuanTrang),
    CONSTRAINT FK_ThongSoQuanNhan_KichCo FOREIGN KEY (MaKichCo) REFERENCES dbo.DM_KichCo (MaKichCo)
);
GO

-- 8. TieuChuanCapPhat: Định mức và niên hạn (tháng) theo mặt hàng & đối tượng
CREATE TABLE dbo.TieuChuanCapPhat (
    MaTieuChuan     VARCHAR(20)  NOT NULL,
    MaQuanTrang     VARCHAR(20)  NOT NULL,
    DoiTuong        NVARCHAR(50) NOT NULL,
    SoLuongDinhMuc  INT          NOT NULL,
    NienHan         INT          NOT NULL,
    CONSTRAINT PK_TieuChuanCapPhat PRIMARY KEY (MaTieuChuan),
    CONSTRAINT UQ_TieuChuanCapPhat_QT_DT UNIQUE (MaQuanTrang, DoiTuong),
    CONSTRAINT FK_TieuChuanCapPhat_QuanTrang FOREIGN KEY (MaQuanTrang) REFERENCES dbo.DM_QuanTrang (MaQuanTrang),
    CONSTRAINT CK_TieuChuanCapPhat_DoiTuong CHECK (
        DoiTuong IN (N'Sĩ quan', N'Quân nhân chuyên nghiệp', N'Hạ sĩ quan - Binh sĩ', N'Học viên')
    ),
    CONSTRAINT CK_TieuChuanCapPhat_SoLuongDM CHECK (SoLuongDinhMuc > 0),
    CONSTRAINT CK_TieuChuanCapPhat_NienHan CHECK (NienHan > 0)
);
GO

-- 9. NhaCungCap: Nguồn cung ứng quân trang
CREATE TABLE dbo.NhaCungCap (
    MaNhaCungCap   VARCHAR(20)   NOT NULL,
    TenNhaCungCap  NVARCHAR(150) NOT NULL,
    SoDienThoai    VARCHAR(20)   NULL,
    DiaChi         NVARCHAR(255) NULL,
    CONSTRAINT PK_NhaCungCap PRIMARY KEY (MaNhaCungCap),
    CONSTRAINT UQ_NhaCungCap_Ten UNIQUE (TenNhaCungCap)
);
GO

-- 10. KhoHang: Kho quân trang duy nhất của tiểu đoàn
CREATE TABLE dbo.KhoHang (
    MaKho   VARCHAR(20)   NOT NULL,
    TenKho  NVARCHAR(150) NOT NULL,
    ViTri   NVARCHAR(255) NULL,
    CONSTRAINT PK_KhoHang PRIMARY KEY (MaKho),
    CONSTRAINT UQ_KhoHang_TenKho UNIQUE (TenKho)
);
GO

/* NHÓM 3: NHẬP KHO */

-- 11. PhieuNhapKho: Thông tin chung chứng từ nhập kho
CREATE TABLE dbo.PhieuNhapKho (
    MaPhieuNhap   VARCHAR(20)  NOT NULL,
    MaKho         VARCHAR(20)  NOT NULL,
    MaNhaCungCap  VARCHAR(20)  NOT NULL,
    NgayNhap      DATETIME2(0) NOT NULL
        CONSTRAINT DF_PhieuNhapKho_NgayNhap DEFAULT SYSDATETIME(),
    NguoiLap      VARCHAR(20)  NOT NULL,
    TrangThai     NVARCHAR(30) NOT NULL
        CONSTRAINT DF_PhieuNhapKho_TrangThai DEFAULT N'Nháp',
    CONSTRAINT PK_PhieuNhapKho PRIMARY KEY (MaPhieuNhap),
    CONSTRAINT FK_PhieuNhapKho_KhoHang FOREIGN KEY (MaKho) REFERENCES dbo.KhoHang (MaKho),
    CONSTRAINT FK_PhieuNhapKho_NhaCungCap FOREIGN KEY (MaNhaCungCap) REFERENCES dbo.NhaCungCap (MaNhaCungCap),
    CONSTRAINT FK_PhieuNhapKho_NguoiDung FOREIGN KEY (NguoiLap) REFERENCES dbo.NguoiDung (MaNguoiDung),
    CONSTRAINT CK_PhieuNhapKho_TrangThai CHECK (
        TrangThai IN (N'Nháp', N'Đã xác nhận', N'Đã hủy')
    )
);
GO

-- 12. ChiTietPhieuNhap: Dòng chi tiết nhập theo mặt hàng và kích cỡ
CREATE TABLE dbo.ChiTietPhieuNhap (
    MaPhieuNhap  VARCHAR(20) NOT NULL,
    MaQuanTrang  VARCHAR(20) NOT NULL,
    MaKichCo     VARCHAR(20) NOT NULL,
    SoLuong      INT         NOT NULL,
    CONSTRAINT PK_ChiTietPhieuNhap PRIMARY KEY (MaPhieuNhap, MaQuanTrang, MaKichCo),
    CONSTRAINT FK_ChiTietPhieuNhap_PhieuNhap FOREIGN KEY (MaPhieuNhap) REFERENCES dbo.PhieuNhapKho (MaPhieuNhap),
    CONSTRAINT FK_ChiTietPhieuNhap_QuanTrang FOREIGN KEY (MaQuanTrang) REFERENCES dbo.DM_QuanTrang (MaQuanTrang),
    CONSTRAINT FK_ChiTietPhieuNhap_KichCo FOREIGN KEY (MaKichCo) REFERENCES dbo.DM_KichCo (MaKichCo),
    CONSTRAINT CK_ChiTietPhieuNhap_SoLuong CHECK (SoLuong > 0)
);
GO

/* NHÓM 4: TỔ CHỨC ĐỢT CẤP PHÁT VÀ BÁO CÁO NHU CẦU ĐẠI ĐỘI */

-- 13. DotCapPhat: Kế hoạch và trạng thái đợt cấp phát
CREATE TABLE dbo.DotCapPhat (
    MaDotCapPhat    VARCHAR(20)   NOT NULL,
    TenDot          NVARCHAR(150) NOT NULL,
    MaKho           VARCHAR(20)   NOT NULL,
    NguoiTao        VARCHAR(20)   NOT NULL,
    NgayTao         DATETIME2(0)  NOT NULL
        CONSTRAINT DF_DotCapPhat_NgayTao DEFAULT SYSDATETIME(),
    HanTongHop      DATE          NOT NULL,
    NgayHenCapPhat  DATE          NOT NULL,
    LoaiDot         NVARCHAR(50)  NOT NULL
        CONSTRAINT DF_DotCapPhat_LoaiDot DEFAULT N'Định kỳ',
    TrangThai       NVARCHAR(30)  NOT NULL
        CONSTRAINT DF_DotCapPhat_TrangThai DEFAULT N'Đang mở',
    CONSTRAINT PK_DotCapPhat PRIMARY KEY (MaDotCapPhat),
    CONSTRAINT FK_DotCapPhat_KhoHang FOREIGN KEY (MaKho) REFERENCES dbo.KhoHang (MaKho),
    CONSTRAINT FK_DotCapPhat_NguoiDung FOREIGN KEY (NguoiTao) REFERENCES dbo.NguoiDung (MaNguoiDung),
    CONSTRAINT CK_DotCapPhat_HanTongHop CHECK (HanTongHop <= NgayHenCapPhat),
    CONSTRAINT CK_DotCapPhat_LoaiDot CHECK (
        LoaiDot IN (N'Định kỳ', N'Đột xuất', N'Cấp đổi', N'May đo')
    ),
    CONSTRAINT CK_DotCapPhat_TrangThai CHECK (
        TrangThai IN (N'Chuẩn bị', N'Đang mở', N'Đã chốt nhu cầu', N'Đang cấp phát', N'Đã đóng', N'Đã hủy')
    )
);
GO

-- 14. DotCapPhat_QuanTrang: Mặt hàng của đợt và tổng nhu cầu đã chốt
CREATE TABLE dbo.DotCapPhat_QuanTrang (
    MaDotCapPhat       VARCHAR(20) NOT NULL,
    MaQuanTrang        VARCHAR(20) NOT NULL,
    SoLuongNhuCauChot  INT         NULL,
    CONSTRAINT PK_DotCapPhat_QuanTrang PRIMARY KEY (MaDotCapPhat, MaQuanTrang),
    CONSTRAINT FK_DotCapPhat_QT_Dot FOREIGN KEY (MaDotCapPhat) REFERENCES dbo.DotCapPhat (MaDotCapPhat),
    CONSTRAINT FK_DotCapPhat_QT_QuanTrang FOREIGN KEY (MaQuanTrang) REFERENCES dbo.DM_QuanTrang (MaQuanTrang),
    CONSTRAINT CK_DotCapPhat_QT_SoLuongChot CHECK (
        SoLuongNhuCauChot IS NULL OR SoLuongNhuCauChot >= 0
    )
);
GO

-- 15. DotCapPhat_DonVi: Danh sách đại đội tham gia đợt cấp phát
CREATE TABLE dbo.DotCapPhat_DonVi (
    MaDotCapPhat  VARCHAR(20) NOT NULL,
    MaDonVi       VARCHAR(20) NOT NULL,
    CONSTRAINT PK_DotCapPhat_DonVi PRIMARY KEY (MaDotCapPhat, MaDonVi),
    CONSTRAINT FK_DotCapPhat_DV_Dot FOREIGN KEY (MaDotCapPhat) REFERENCES dbo.DotCapPhat (MaDotCapPhat),
    CONSTRAINT FK_DotCapPhat_DV_DonVi FOREIGN KEY (MaDonVi) REFERENCES dbo.DonVi (MaDonVi)
);
GO

-- 16. BaoCaoCapPhatDonVi: Báo cáo nhu cầu của từng đại đội trong đợt
CREATE TABLE dbo.BaoCaoCapPhatDonVi (
    MaBaoCao      VARCHAR(20)  NOT NULL,
    MaDotCapPhat  VARCHAR(20)  NOT NULL,
    MaDonVi       VARCHAR(20)  NOT NULL,
    NguoiGui      VARCHAR(20)  NULL,
    NgayGui       DATETIME2(0) NULL,
    TrangThai     NVARCHAR(30) NOT NULL
        CONSTRAINT DF_BaoCaoCapPhatDonVi_TrangThai DEFAULT N'Đang lập',
    CONSTRAINT PK_BaoCaoCapPhatDonVi PRIMARY KEY (MaBaoCao),
    CONSTRAINT UQ_BaoCaoCapPhatDonVi_Dot_DV UNIQUE (MaDotCapPhat, MaDonVi),
    CONSTRAINT FK_BaoCaoCapPhatDonVi_DotDonVi FOREIGN KEY (MaDotCapPhat, MaDonVi)
        REFERENCES dbo.DotCapPhat_DonVi (MaDotCapPhat, MaDonVi),
    CONSTRAINT FK_BaoCaoCapPhatDonVi_NguoiGui FOREIGN KEY (NguoiGui)
        REFERENCES dbo.NguoiDung (MaNguoiDung),
    CONSTRAINT CK_BaoCaoCapPhatDonVi_TrangThai CHECK (
        TrangThai IN (N'Đang lập', N'Đã gửi', N'Yêu cầu sửa', N'Đã chốt', N'Đã gộp vào phiếu', N'Đã hủy')
    ),
    CONSTRAINT CK_BaoCaoCapPhatDonVi_NguoiGui CHECK (
        TrangThai NOT IN (N'Đã gửi', N'Đã chốt', N'Đã gộp vào phiếu')
        OR (NguoiGui IS NOT NULL AND NgayGui IS NOT NULL)
    )
);
GO

-- 17. ChiTietBaoCaoCapPhat: Nhu cầu đề nghị theo từng quân nhân và mặt hàng
CREATE TABLE dbo.ChiTietBaoCaoCapPhat (
    MaBaoCao     VARCHAR(20) NOT NULL,
    MaQuanNhan   VARCHAR(20) NOT NULL,
    MaQuanTrang  VARCHAR(20) NOT NULL,
    SoLuong      INT         NOT NULL,
    CONSTRAINT PK_ChiTietBaoCaoCapPhat PRIMARY KEY (MaBaoCao, MaQuanNhan, MaQuanTrang),
    CONSTRAINT FK_ChiTietBaoCao_BaoCao FOREIGN KEY (MaBaoCao) REFERENCES dbo.BaoCaoCapPhatDonVi (MaBaoCao),
    CONSTRAINT FK_ChiTietBaoCao_QuanNhan FOREIGN KEY (MaQuanNhan) REFERENCES dbo.QuanNhan (MaQuanNhan),
    CONSTRAINT FK_ChiTietBaoCao_QuanTrang FOREIGN KEY (MaQuanTrang) REFERENCES dbo.DM_QuanTrang (MaQuanTrang),
    CONSTRAINT CK_ChiTietBaoCao_SoLuong CHECK (SoLuong > 0)
);
GO

/* NHÓM 5: XUẤT KHO, PHÂN BỔ, THỰC NHẬN CÁ NHÂN VÀ TỒN KHO */

-- 18. PhieuXuatKho: Chứng từ xuất, phê duyệt và xác nhận xuất
CREATE TABLE dbo.PhieuXuatKho (
    MaPhieuXuat   VARCHAR(20)  NOT NULL,
    MaKho         VARCHAR(20)  NOT NULL,
    MaDotCapPhat  VARCHAR(20)  NULL,
    MaDonViNhan   VARCHAR(20)  NULL,
    NgayLap       DATETIME2(0) NOT NULL
        CONSTRAINT DF_PhieuXuatKho_NgayLap DEFAULT SYSDATETIME(),
    NguoiLap      VARCHAR(20)  NOT NULL,
    NguoiDuyet    VARCHAR(20)  NULL,
    NgayDuyet     DATETIME2(0) NULL,
    NguoiXuat     VARCHAR(20)  NULL,
    NgayXuat      DATETIME2(0) NULL,
    LoaiXuat      NVARCHAR(50) NOT NULL
        CONSTRAINT DF_PhieuXuatKho_LoaiXuat DEFAULT N'Theo đợt',
    TrangThai     NVARCHAR(30) NOT NULL
        CONSTRAINT DF_PhieuXuatKho_TrangThai DEFAULT N'Nháp',
    CONSTRAINT PK_PhieuXuatKho PRIMARY KEY (MaPhieuXuat),
    CONSTRAINT FK_PhieuXuatKho_KhoHang FOREIGN KEY (MaKho) REFERENCES dbo.KhoHang (MaKho),
    CONSTRAINT FK_PhieuXuatKho_DotCapPhat FOREIGN KEY (MaDotCapPhat) REFERENCES dbo.DotCapPhat (MaDotCapPhat),
    CONSTRAINT FK_PhieuXuatKho_DonViNhan FOREIGN KEY (MaDonViNhan) REFERENCES dbo.DonVi (MaDonVi),
    CONSTRAINT FK_PhieuXuatKho_NguoiLap FOREIGN KEY (NguoiLap) REFERENCES dbo.NguoiDung (MaNguoiDung),
    CONSTRAINT FK_PhieuXuatKho_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES dbo.NguoiDung (MaNguoiDung),
    CONSTRAINT FK_PhieuXuatKho_NguoiXuat FOREIGN KEY (NguoiXuat) REFERENCES dbo.NguoiDung (MaNguoiDung),
    CONSTRAINT CK_PhieuXuatKho_LoaiXuat CHECK (
        LoaiXuat IN (N'Theo đợt', N'Đột xuất', N'Cấp đổi', N'May đo')
    ),
    CONSTRAINT CK_PhieuXuatKho_TrangThai CHECK (
        TrangThai IN (N'Nháp', N'Chờ duyệt', N'Đã duyệt', N'Đã xuất kho', N'Đã hủy')
    ),
    CONSTRAINT CK_PhieuXuatKho_LoaiXuat_Dot CHECK (
        (LoaiXuat = N'Theo đợt' AND MaDotCapPhat IS NOT NULL)
        OR LoaiXuat <> N'Theo đợt'
    ),
    CONSTRAINT CK_PhieuXuatKho_DongBoTrangThai CHECK (
        (TrangThai IN (N'Nháp', N'Chờ duyệt') AND NguoiDuyet IS NULL AND NgayDuyet IS NULL AND NguoiXuat IS NULL AND NgayXuat IS NULL)
        OR (TrangThai = N'Đã duyệt' AND NguoiDuyet IS NOT NULL AND NgayDuyet IS NOT NULL AND NguoiXuat IS NULL AND NgayXuat IS NULL)
        OR (TrangThai = N'Đã xuất kho' AND NguoiDuyet IS NOT NULL AND NgayDuyet IS NOT NULL AND NguoiXuat IS NOT NULL AND NgayXuat IS NOT NULL)
        OR (TrangThai = N'Đã hủy' AND NguoiXuat IS NULL AND NgayXuat IS NULL)
    )
);
GO

-- 19. ChiTietPhieuXuat: Tổng số lượng xuất theo từng mặt hàng
CREATE TABLE dbo.ChiTietPhieuXuat (
    MaPhieuXuat  VARCHAR(20) NOT NULL,
    MaQuanTrang  VARCHAR(20) NOT NULL,
    SoLuong      INT         NOT NULL,
    CONSTRAINT PK_ChiTietPhieuXuat PRIMARY KEY (MaPhieuXuat, MaQuanTrang),
    CONSTRAINT FK_ChiTietPhieuXuat_PhieuXuat FOREIGN KEY (MaPhieuXuat) REFERENCES dbo.PhieuXuatKho (MaPhieuXuat),
    CONSTRAINT FK_ChiTietPhieuXuat_QuanTrang FOREIGN KEY (MaQuanTrang) REFERENCES dbo.DM_QuanTrang (MaQuanTrang),
    CONSTRAINT CK_ChiTietPhieuXuat_SoLuong CHECK (SoLuong > 0)
);
GO

-- 20. ChiTietPhieuXuat_QuanNhan: Phân bổ theo quân nhân và kích cỡ tại thời điểm lập phiếu
CREATE TABLE dbo.ChiTietPhieuXuat_QuanNhan (
    MaPhieuXuat  VARCHAR(20) NOT NULL,
    MaQuanTrang  VARCHAR(20) NOT NULL,
    MaQuanNhan   VARCHAR(20) NOT NULL,
    MaKichCo     VARCHAR(20) NOT NULL,
    SoLuong      INT         NOT NULL,
    CONSTRAINT PK_ChiTietPhieuXuat_QuanNhan PRIMARY KEY (MaPhieuXuat, MaQuanTrang, MaQuanNhan),
    CONSTRAINT FK_ChiTietPX_QN_ChiTietPX FOREIGN KEY (MaPhieuXuat, MaQuanTrang)
        REFERENCES dbo.ChiTietPhieuXuat (MaPhieuXuat, MaQuanTrang),
    CONSTRAINT FK_ChiTietPX_QN_QuanNhan FOREIGN KEY (MaQuanNhan) REFERENCES dbo.QuanNhan (MaQuanNhan),
    CONSTRAINT FK_ChiTietPX_QN_KichCo FOREIGN KEY (MaKichCo) REFERENCES dbo.DM_KichCo (MaKichCo),
    CONSTRAINT CK_ChiTietPX_QN_SoLuong CHECK (SoLuong > 0)
);
GO

-- 21. CapPhatCaNhan: Lịch sử thực nhận và theo dõi sử dụng (8 thuộc tính theo Phương án A BCNF)
CREATE TABLE dbo.CapPhatCaNhan (
    MaCapPhat        VARCHAR(20)  NOT NULL,
    MaPhieuXuat      VARCHAR(20)  NOT NULL,
    MaQuanTrang      VARCHAR(20)  NOT NULL,
    MaQuanNhan       VARCHAR(20)  NOT NULL,
    SoLuong          INT          NOT NULL,
    NgayNhan         DATE         NOT NULL
        CONSTRAINT DF_CapPhatCaNhan_NgayNhan DEFAULT CAST(SYSDATETIME() AS DATE),
    HanSuDung        DATE         NOT NULL,
    TrangThaiSuDung  NVARCHAR(30) NOT NULL
        CONSTRAINT DF_CapPhatCaNhan_TrangThai DEFAULT N'Đang sử dụng',
    CONSTRAINT PK_CapPhatCaNhan PRIMARY KEY (MaCapPhat),
    CONSTRAINT FK_CapPhatCaNhan_PhanBo FOREIGN KEY (MaPhieuXuat, MaQuanTrang, MaQuanNhan)
        REFERENCES dbo.ChiTietPhieuXuat_QuanNhan (MaPhieuXuat, MaQuanTrang, MaQuanNhan),
    CONSTRAINT CK_CapPhatCaNhan_SoLuong CHECK (SoLuong > 0),
    CONSTRAINT CK_CapPhatCaNhan_HanSuDung CHECK (HanSuDung >= NgayNhan),
    CONSTRAINT CK_CapPhatCaNhan_TrangThai CHECK (
        TrangThaiSuDung IN (N'Đang sử dụng', N'Hết hạn', N'Hư hỏng', N'Đã thu hồi', N'Đã cấp đổi')
    )
);
GO

-- 22. TonKho: Tồn hiện hành theo (MaKho, MaQuanTrang, MaKichCo)
CREATE TABLE dbo.TonKho (
    MaKho        VARCHAR(20) NOT NULL,
    MaQuanTrang  VARCHAR(20) NOT NULL,
    MaKichCo     VARCHAR(20) NOT NULL,
    SoLuong      INT         NOT NULL
        CONSTRAINT DF_TonKho_SoLuong DEFAULT 0,
    CONSTRAINT PK_TonKho PRIMARY KEY (MaKho, MaQuanTrang, MaKichCo),
    CONSTRAINT FK_TonKho_KhoHang FOREIGN KEY (MaKho) REFERENCES dbo.KhoHang (MaKho),
    CONSTRAINT FK_TonKho_QuanTrang FOREIGN KEY (MaQuanTrang) REFERENCES dbo.DM_QuanTrang (MaQuanTrang),
    CONSTRAINT FK_TonKho_KichCo FOREIGN KEY (MaKichCo) REFERENCES dbo.DM_KichCo (MaKichCo),
    CONSTRAINT CK_TonKho_SoLuong CHECK (SoLuong >= 0)
);
GO

/* CHỈ MỤC PHỤ TRỢ TỐI ƯU TRA CỨU VÀ THỐNG KÊ */
CREATE INDEX IX_DonVi_MaDonViCha              ON dbo.DonVi (MaDonViCha);
CREATE INDEX IX_QuanNhan_MaDonVi_DoiTuong     ON dbo.QuanNhan (MaDonVi, DoiTuong, TrangThai);
CREATE INDEX IX_NguoiDung_MaVaiTro_MaDonVi    ON dbo.NguoiDung (MaVaiTro, MaDonVi);
CREATE INDEX IX_DM_QuanTrang_ChungLoai        ON dbo.DM_QuanTrang (ChungLoai, TrangThai);
CREATE INDEX IX_PhieuNhapKho_TrangThai_Ngay   ON dbo.PhieuNhapKho (TrangThai, NgayNhap) INCLUDE (MaKho, MaNhaCungCap, NguoiLap);
CREATE INDEX IX_DotCapPhat_TrangThai          ON dbo.DotCapPhat (TrangThai, HanTongHop, NgayHenCapPhat);
CREATE INDEX IX_BaoCaoCapPhatDonVi_Dot_TT     ON dbo.BaoCaoCapPhatDonVi (MaDotCapPhat, TrangThai) INCLUDE (MaDonVi, NgayGui);
CREATE INDEX IX_ChiTietBaoCao_QN_QT           ON dbo.ChiTietBaoCaoCapPhat (MaQuanNhan, MaQuanTrang) INCLUDE (SoLuong);
CREATE INDEX IX_PhieuXuatKho_Dot_TT           ON dbo.PhieuXuatKho (MaDotCapPhat, TrangThai, NgayLap) INCLUDE (MaKho, MaDonViNhan, LoaiXuat);
CREATE INDEX IX_ChiTietPX_QN_QT_KC            ON dbo.ChiTietPhieuXuat_QuanNhan (MaPhieuXuat, MaQuanTrang, MaKichCo) INCLUDE (SoLuong);
CREATE INDEX IX_CapPhatCaNhan_QN_QT_Ngay      ON dbo.CapPhatCaNhan (MaQuanNhan, MaQuanTrang, NgayNhan) INCLUDE (MaPhieuXuat, SoLuong, HanSuDung, TrangThaiSuDung);
GO

PRINT N'[OK] Đã tạo CSDL QuanLyQuanTrang (22 bảng chuẩn BCNF, 40 khóa ngoại trực tiếp, 11 chỉ mục).';
GO
