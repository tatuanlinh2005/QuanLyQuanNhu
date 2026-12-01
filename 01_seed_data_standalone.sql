
/* Dữ liệu mẫu */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE QuanLyQuanTrang;
GO

SET NOCOUNT ON;
GO

/* 1. DonVi (4 dòng) */
INSERT INTO dbo.DonVi (MaDonVi, TenDonVi, MaDonViCha, CapDonVi) VALUES
('TD01',  N'Tiểu đoàn 1',    NULL,  N'Tiểu đoàn'),
('DD157', N'Đại đội 157',   'TD01', N'Đại đội'),
('DD158', N'Đại đội 158',   'TD01', N'Đại đội'),
('DD159', N'Đại đội 159',   'TD01', N'Đại đội'),
('DD160', N'Đại đội 160',   'TD01', N'Đại đội'),
('DD161', N'Đại đội 161',   'TD01', N'Đại đội'),
('DDCLC', N'Đại đội CLC',   'TD01', N'Đại đội'),
('DDB',   N'Tiểu đoàn bộ',  'TD01', N'Đại đội');
GO

/* 2. QuanNhan (15 dòng) */
INSERT INTO dbo.QuanNhan (MaQuanNhan, HoTen, CapBac, ChucVu, DoiTuong, MaDonVi, TrangThai) VALUES
('QN001', N'Vũ Tất Khoa',      N'Thượng tá',      N'Tiểu đoàn trưởng',     N'Sĩ quan',                 'TD01',  N'Đang công tác'),
('QN002', N'Hoàng Đình Lâm',   N'Thượng tá',      N'Tiểu đoàn trưởng',     N'Sĩ quan',                 'TD01',  N'Chuyển đơn vị'),
('QN003', N'Lê Văn Sơn',       N'Thượng úy',      N'Trợ lý',               N'Sĩ quan',                 'DDB',   N'Đang công tác'),
('QN004', N'Tạ Minh Anh',      N'Thiếu tá',       N'Chính trị viên',       N'Sĩ quan',                 'DD159', N'Đang công tác'),
('QN005', N'Phạm Thị Nguyệt',  N'Thượng tá QNCN', N'Bếp trưởng',		   N'Quân nhân chuyên nghiệp', 'DDB',   N'Đang công tác'),
('QN006', N'Trần Ngọc Tuyết',  N'Trung tá QNCN',  N'Nhân viên bếp',        N'Quân nhân chuyên nghiệp', 'DDB',   N'Đang công tác'),
('QN007', N'Bùi Quang Khải',   N'Trung sĩ',       N'Tiểu đội trưởng',      N'Hạ sĩ quan - Binh sĩ',    'DDB',   N'Đang công tác'),
('QN008', N'Hoàng Gia Bảo',    N'Hạ sĩ',          N'Chiến sĩ',             N'Hạ sĩ quan - Binh sĩ',    'DDB',   N'Đang công tác'),
('QN009', N'Ngô Tiến Đạt',     N'Binh nhất',      N'Chiến sĩ bếp',         N'Hạ sĩ quan - Binh sĩ',    'DDB',   N'Đang công tác'),
('QN010', N'Đặng Công Minh',   N'Binh nhất',      N'Chiến sĩ bếp',         N'Hạ sĩ quan - Binh sĩ',    'DDB',   N'Đang công tác'),
('QN011', N'Phan Thanh Tùng',  N'Binh nhì',       N'Chiến sĩ thông tin',   N'Hạ sĩ quan - Binh sĩ',    'DDB',   N'Đang công tác'),
('QN012', N'Trần Hữu Phước',   N'Hạ sĩ',          N'Chiến sĩ thông tin',   N'Hạ sĩ quan - Binh sĩ',    'DDB',   N'Đang công tác'),
('QN013', N'Lê Thị Hiền',      N'Thượng sĩ',      N'Học viên',             N'Học viên',                'DD157', N'Đang công tác'),
('QN014', N'Nguyễn Đức Chiến', N'Trung sĩ',       N'Học viên',             N'Học viên',                'DD158', N'Đang công tác'),
('QN015', N'Lý Văn Cường',     N'Hạ sĩ',          N'Chiến sĩ',             N'Hạ sĩ quan - Binh sĩ',    'DDB',   N'Xuất ngũ');
GO

/* 3. VaiTro (4 dòng) */
INSERT INTO dbo.VaiTro (MaVaiTro, TenVaiTro) VALUES
('VT_CBQN',     N'Cán bộ quân nhu'),
('VT_CBDD',     N'Cán bộ đại đội'),
('VT_PHEDUYET', N'Người có thẩm quyền phê duyệt'),
('VT_THUKHO',   N'Thủ kho quân trang');
GO

/* 4. NguoiDung (7 dòng, mật khẩu băm SHA-256 hex) */
INSERT INTO dbo.NguoiDung (MaNguoiDung, TenDangNhap, MatKhauHash, HoTen, MaVaiTro, MaDonVi, TrangThai) VALUES
('ND01', 'cbqn_01',      CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CAST('cbqn_01'      AS NVARCHAR(50)) + N'|QLQT_SALT_2026|' + N'123456aA@'),   2), N'Nguyễn Quang Huy', 'VT_CBQN',     'TD01',  N'Đang hoạt động'),
('ND02', 'thukho_01',    CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CAST('thukho_01'    AS NVARCHAR(50)) + N'|QLQT_SALT_2026|' + N'123456aA@'),   2), N'Lê Văn Sơn',       'VT_THUKHO',   'TD01',  N'Đang hoạt động'),
('ND03', 'pheduyet_01',  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CAST('pheduyet_01'  AS NVARCHAR(50)) + N'|QLQT_SALT_2026|' + N'123456aA@'),   2), N'Trần Văn Minh',    'VT_PHEDUYET', 'TD01',  N'Đang hoạt động'),
('ND04', 'cbdd_157',     CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CAST('cbdd_157'     AS NVARCHAR(50)) + N'|QLQT_SALT_2026|' + N'123456aA@'),   2), N'Nguyễn Văn Hùng',  'VT_CBDD',     'DD157', N'Đang hoạt động'),
('ND05', 'cbdd_158',     CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CAST('cbdd_158'     AS NVARCHAR(50)) + N'|QLQT_SALT_2026|' + N'123456aA@'),   2), N'Trần Minh Quân',   'VT_CBDD',     'DD158', N'Đang hoạt động'),
('ND06', 'cbdd_159',     CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CAST('cbdd_159'     AS NVARCHAR(50)) + N'|QLQT_SALT_2026|' + N'123456aA@'),   2), N'Lê Hoàng Nam',     'VT_CBDD',     'DD159', N'Đang hoạt động'),
('ND07', 'cbqn_02',      CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CAST('cbqn_01'      AS NVARCHAR(50)) + N'|QLQT_SALT_2026|' + N'123456aA@'),   2), N'Trần Ngọc Lan',    'VT_CBQN',     'TD01',  N'Đang hoạt động');
GO

/* 5. DM_QuanTrang (8 dòng) */
INSERT INTO dbo.DM_QuanTrang (MaQuanTrang, TenQuanTrang, ChungLoai, DonViTinh, CoKichCo, TrangThai) VALUES
('QT01', N'Quân phục thường dùng K08', N'Quân phục',         N'Bộ',    1, N'Ngừng sử dụng'),
('QT09', N'Quân phục thường dùng K16', N'Quân phục',         N'Bộ',    1, N'Đang sử dụng'),
('QT02', N'Quân phục dã chiến K20',    N'Quân phục',         N'Bộ',    1, N'Đang sử dụng'),
('QT03', N'Giày da sĩ quan',           N'Giày dép',          N'Đôi',   1, N'Đang sử dụng'),
('QT04', N'Giày vải cao cổ dã chiến',  N'Giày dép',          N'Đôi',   1, N'Đang sử dụng'),
('QT05', N'Mũ cối chiến sĩ',           N'Mũ nón',            N'Chiếc', 1, N'Đang sử dụng'),
('QT06', N'Ba lô con cóc K07',         N'Trang bị cá nhân',  N'Chiếc', 0, N'Đang sử dụng'),
('QT07', N'Thắt lưng da quân dụng',    N'Phụ kiện',          N'Chiếc', 0, N'Đang sử dụng'),
('QT08', N'Màn tuyn cá nhân',          N'Quân nhu sinh hoạt',N'Chiếc', 0, N'Đang sử dụng');
GO

/* 6. DM_KichCo (11 dòng) */
INSERT INTO dbo.DM_KichCo (MaKichCo, TenKichCo, NhomKichCo) VALUES
('KC_KAD', N'Không áp dụng', N'Không áp dụng'),
('KC_S3',  N'Số 3',          N'Quần áo'),
('KC_S4',  N'Số 4',          N'Quần áo'),
('KC_S5',  N'Số 5',          N'Quần áo'),
('KC_S6',  N'Số 6',          N'Quần áo'),
('KC_G40', N'Cỡ 40',         N'Giày dép'),
('KC_G41', N'Cỡ 41',         N'Giày dép'),
('KC_G42', N'Cỡ 42',         N'Giày dép'),
('KC_G43', N'Cỡ 43',         N'Giày dép'),
('KC_M57', N'Cỡ 57',         N'Mũ nón'),
('KC_M58', N'Cỡ 58',         N'Mũ nón');
GO

/* 7. ThongSoQuanNhan (41 dòng) */
INSERT INTO dbo.ThongSoQuanNhan (MaQuanNhan, MaQuanTrang, MaKichCo) VALUES
('QN001', 'QT01', 'KC_S5'), ('QN001', 'QT02', 'KC_S5'), ('QN001', 'QT03', 'KC_G42'),
('QN002', 'QT01', 'KC_S5'), ('QN002', 'QT02', 'KC_S5'), ('QN002', 'QT03', 'KC_G42'),
('QN003', 'QT01', 'KC_S5'), ('QN003', 'QT02', 'KC_S4'), ('QN003', 'QT03', 'KC_G42'),
('QN004', 'QT01', 'KC_S4'), ('QN004', 'QT02', 'KC_S4'), ('QN004', 'QT03', 'KC_G41'),
('QN005', 'QT01', 'KC_S4'), ('QN005', 'QT02', 'KC_S4'), ('QN005', 'QT03', 'KC_G41'),
('QN006', 'QT01', 'KC_S4'), ('QN006', 'QT02', 'KC_S4'), ('QN006', 'QT03', 'KC_G41'),
('QN007', 'QT02', 'KC_S4'), ('QN007', 'QT04', 'KC_G41'), ('QN007', 'QT05', 'KC_M57'),
('QN008', 'QT02', 'KC_S4'), ('QN008', 'QT04', 'KC_G41'), ('QN008', 'QT05', 'KC_M57'),
('QN009', 'QT02', 'KC_S5'), ('QN009', 'QT04', 'KC_G42'), ('QN009', 'QT05', 'KC_M58'),
('QN010', 'QT02', 'KC_S5'), ('QN010', 'QT04', 'KC_G42'), ('QN010', 'QT05', 'KC_M58'),
('QN011', 'QT02', 'KC_S4'), ('QN011', 'QT04', 'KC_G41'), ('QN011', 'QT05', 'KC_M57'),
('QN012', 'QT02', 'KC_S3'), ('QN012', 'QT04', 'KC_G40'),
('QN013', 'QT02', 'KC_S4'), ('QN013', 'QT04', 'KC_G41'), ('QN013', 'QT05', 'KC_M57'),
('QN014', 'QT02', 'KC_S5'), ('QN014', 'QT04', 'KC_G42'), ('QN014', 'QT05', 'KC_M58');
GO

/* 8. TieuChuanCapPhat (17 dòng) */
INSERT INTO dbo.TieuChuanCapPhat (MaTieuChuan, MaQuanTrang, DoiTuong, SoLuongDinhMuc, NienHan) VALUES
('TC001', 'QT01', N'Sĩ quan',                 2, 24),
('TC002', 'QT01', N'Quân nhân chuyên nghiệp', 2, 24),
('TC003', 'QT02', N'Sĩ quan',                 2, 24),
('TC004', 'QT02', N'Quân nhân chuyên nghiệp', 2, 24),
('TC005', 'QT02', N'Hạ sĩ quan - Binh sĩ',    2, 12),
('TC006', 'QT02', N'Học viên',                2, 12),
('TC007', 'QT03', N'Sĩ quan',                 1, 24),
('TC008', 'QT03', N'Quân nhân chuyên nghiệp', 1, 24),
('TC009', 'QT04', N'Hạ sĩ quan - Binh sĩ',    2, 12),
('TC010', 'QT04', N'Học viên',                2, 12),
('TC011', 'QT05', N'Hạ sĩ quan - Binh sĩ',    1, 24),
('TC012', 'QT05', N'Học viên',                1, 24),
('TC013', 'QT06', N'Sĩ quan',                 1, 36),
('TC014', 'QT06', N'Hạ sĩ quan - Binh sĩ',    1, 24),
('TC015', 'QT07', N'Sĩ quan',                 1, 24),
('TC016', 'QT07', N'Hạ sĩ quan - Binh sĩ',    1, 24),
('TC017', 'QT08', N'Hạ sĩ quan - Binh sĩ',    1, 24);
GO

/* 9. NhaCungCap (3 dòng) */
INSERT INTO dbo.NhaCungCap (MaNhaCungCap, TenNhaCungCap, SoDienThoai, DiaChi) VALUES
('NCC01', N'Công ty Cổ phần X20', '02438551234', N'35 Phan Đình Giót, Thanh Xuân, Hà Nội'),
('NCC02', N'Công ty Cổ phần 26',  '02438276543', N'Long Biên, Hà Nội'),
('NCC03', N'Tổng Công ty 28',     '02838942222', N'Số 3 Nguyễn Oanh, Gò Vấp, TP. Hồ Chí Minh');
GO

/* 10. KhoHang (1 dòng) */
INSERT INTO dbo.KhoHang (MaKho, TenKho, ViTri) VALUES
('KHO01', N'Kho Quân trang Tiểu đoàn 1', N'Nhà kho S9-1');
GO

/* 11. PhieuNhapKho (5 dòng) */
INSERT INTO dbo.PhieuNhapKho (MaPhieuNhap, MaKho, MaNhaCungCap, NgayNhap, NguoiLap, TrangThai) VALUES
('PN2025_001', 'KHO01', 'NCC01', '2025-11-10T10:00:00', 'ND01', N'Đã xác nhận'),
('PN2026_001', 'KHO01', 'NCC01', '2026-01-05T10:00:00', 'ND01', N'Đã xác nhận'),
('PN2026_002', 'KHO01', 'NCC02', '2026-01-10T11:15:00', 'ND01', N'Đã xác nhận'),
('PN2026_003', 'KHO01', 'NCC03', '2026-06-15T15:30:00', 'ND07', N'Đã xác nhận'),
('PN2026_004', 'KHO01', 'NCC01', '2026-11-24T09:00:00', 'ND01', N'Nháp');
GO

/* 12. ChiTietPhieuNhap (23 dòng) */
INSERT INTO dbo.ChiTietPhieuNhap (MaPhieuNhap, MaQuanTrang, MaKichCo, SoLuong) VALUES
('PN2025_001', 'QT02', 'KC_S4',  10),
('PN2025_001', 'QT04', 'KC_G41', 10),
('PN2025_001', 'QT07', 'KC_KAD', 10),
('PN2026_001', 'QT01', 'KC_S4',  20),
('PN2026_001', 'QT01', 'KC_S5',  25),
('PN2026_001', 'QT02', 'KC_S3',  20),
('PN2026_001', 'QT02', 'KC_S4',  35),
('PN2026_001', 'QT02', 'KC_S5',  30),
('PN2026_001', 'QT05', 'KC_M57', 25),
('PN2026_001', 'QT05', 'KC_M58', 25),
('PN2026_002', 'QT03', 'KC_G41', 15),
('PN2026_002', 'QT03', 'KC_G42', 15),
('PN2026_002', 'QT04', 'KC_G40', 20),
('PN2026_002', 'QT04', 'KC_G41', 30),
('PN2026_002', 'QT04', 'KC_G42', 25),
('PN2026_002', 'QT06', 'KC_KAD', 40),
('PN2026_002', 'QT07', 'KC_KAD', 50),
('PN2026_002', 'QT08', 'KC_KAD', 45),
('PN2026_003', 'QT02', 'KC_S4',  15),
('PN2026_003', 'QT02', 'KC_S5',  10),
('PN2026_003', 'QT06', 'KC_KAD', 15),
('PN2026_004', 'QT01', 'KC_S4',  10),
('PN2026_004', 'QT07', 'KC_KAD', 20);
GO

/* 13. DotCapPhat (4 dòng) */
INSERT INTO dbo.DotCapPhat (MaDotCapPhat, TenDot, MaKho, NguoiTao, NgayTao, HanTongHop, NgayHenCapPhat, LoaiDot, TrangThai) VALUES
('DOT2025_01', N'Đợt cấp phát bổ sung chiến sĩ cuối năm 2025',          'KHO01', 'ND01', '2025-11-10T14:00:00', '2025-11-12', '2025-11-15', N'Định kỳ', N'Đã đóng'),
('DOT2026_01', N'Đợt cấp phát định kỳ Sĩ quan và QNCN đầu năm 2026',    'KHO01', 'ND01', '2026-01-12T08:00:00', '2026-01-18', '2026-01-25', N'Định kỳ', N'Đã đóng'),
('DOT2026_02', N'Đợt cấp phát huấn luyện Quý IV/2026',                  'KHO01', 'ND07', '2026-10-01T08:00:00', '2026-10-10', '2026-10-20', N'Định kỳ', N'Đang cấp phát'),
('DOT2026_03', N'Đợt cấp phát bù niên hạn cuối năm 2026',               'KHO01', 'ND01', '2026-11-26T08:00:00', '2026-12-10', '2026-12-20', N'Định kỳ', N'Đang mở');
GO

/* 14. DotCapPhat_QuanTrang (16 dòng) */
INSERT INTO dbo.DotCapPhat_QuanTrang (MaDotCapPhat, MaQuanTrang, SoLuongNhuCauChot) VALUES
('DOT2025_01', 'QT02', 4),  ('DOT2025_01', 'QT04', 4),  ('DOT2025_01', 'QT07', 2),
('DOT2026_01', 'QT01', 12), ('DOT2026_01', 'QT03', 6),  ('DOT2026_01', 'QT06', 3), ('DOT2026_01', 'QT07', 3),
('DOT2026_02', 'QT02', 10), ('DOT2026_02', 'QT04', 10), ('DOT2026_02', 'QT05', 5), ('DOT2026_02', 'QT06', 3), ('DOT2026_02', 'QT08', 3),
('DOT2026_03', 'QT02', NULL), ('DOT2026_03', 'QT04', NULL), ('DOT2026_03', 'QT05', NULL), ('DOT2026_03', 'QT07', NULL);
GO

/* 15. DotCapPhat_DonVi (10 dòng) */
INSERT INTO dbo.DotCapPhat_DonVi (MaDotCapPhat, MaDonVi) VALUES
('DOT2025_01', 'DD01'),
('DOT2026_01', 'DD01'), ('DOT2026_01', 'DD02'), ('DOT2026_01', 'DD03'),
('DOT2026_02', 'DD01'), ('DOT2026_02', 'DD02'), ('DOT2026_02', 'DD03'),
('DOT2026_03', 'DD01'), ('DOT2026_03', 'DD02'), ('DOT2026_03', 'DD03');
GO

/* 16. BaoCaoCapPhatDonVi (9 dòng) */
INSERT INTO dbo.BaoCaoCapPhatDonVi (MaBaoCao, MaDotCapPhat, MaDonVi, NguoiGui, NgayGui, TrangThai) VALUES
('BC2025_01', 'DOT2025_01', 'DD01', 'ND04', '2025-11-12T09:00:00', N'Đã gộp vào phiếu'),
('BC2026_01', 'DOT2026_01', 'DD01', 'ND04', '2026-01-16T09:00:00', N'Đã gộp vào phiếu'),
('BC2026_02', 'DOT2026_01', 'DD02', 'ND05', '2026-01-17T10:30:00', N'Đã gộp vào phiếu'),
('BC2026_03', 'DOT2026_01', 'DD03', 'ND06', '2026-01-18T14:00:00', N'Đã gộp vào phiếu'),
('BC2026_04', 'DOT2026_02', 'DD01', 'ND04', '2026-10-08T10:00:00', N'Đã gộp vào phiếu'),
('BC2026_05', 'DOT2026_02', 'DD02', 'ND05', '2026-10-09T11:00:00', N'Đã gộp vào phiếu'),
('BC2026_06', 'DOT2026_02', 'DD03', 'ND06', '2026-10-10T15:00:00', N'Đã gộp vào phiếu'),
('BC2026_07', 'DOT2026_03', 'DD01', 'ND04', '2026-11-28T09:00:00', N'Đã gửi'),
('BC2026_08', 'DOT2026_03', 'DD02', NULL,   NULL,                  N'Đang lập');
GO

/* 17. ChiTietBaoCaoCapPhat (49 dòng) */
INSERT INTO dbo.ChiTietBaoCaoCapPhat (MaBaoCao, MaQuanNhan, MaQuanTrang, SoLuong) VALUES
('BC2025_01', 'QN007', 'QT02', 2), ('BC2025_01', 'QN007', 'QT04', 2), ('BC2025_01', 'QN007', 'QT07', 1),
('BC2025_01', 'QN008', 'QT02', 2), ('BC2025_01', 'QN008', 'QT04', 2), ('BC2025_01', 'QN008', 'QT07', 1),
('BC2026_01', 'QN001', 'QT01', 2), ('BC2026_01', 'QN001', 'QT03', 1), ('BC2026_01', 'QN001', 'QT06', 1), ('BC2026_01', 'QN001', 'QT07', 1),
('BC2026_01', 'QN004', 'QT01', 2), ('BC2026_01', 'QN004', 'QT03', 1),
('BC2026_02', 'QN002', 'QT01', 2), ('BC2026_02', 'QN002', 'QT03', 1), ('BC2026_02', 'QN002', 'QT06', 1), ('BC2026_02', 'QN002', 'QT07', 1),
('BC2026_02', 'QN005', 'QT01', 2), ('BC2026_02', 'QN005', 'QT03', 1),
('BC2026_03', 'QN003', 'QT01', 2), ('BC2026_03', 'QN003', 'QT03', 1), ('BC2026_03', 'QN003', 'QT06', 1), ('BC2026_03', 'QN003', 'QT07', 1),
('BC2026_03', 'QN006', 'QT01', 2), ('BC2026_03', 'QN006', 'QT03', 1),
('BC2026_04', 'QN013', 'QT02', 2), ('BC2026_04', 'QN013', 'QT04', 2), ('BC2026_04', 'QN013', 'QT05', 1),
('BC2026_05', 'QN009', 'QT02', 2), ('BC2026_05', 'QN009', 'QT04', 2), ('BC2026_05', 'QN009', 'QT05', 1), ('BC2026_05', 'QN009', 'QT06', 1), ('BC2026_05', 'QN009', 'QT08', 1),
('BC2026_05', 'QN010', 'QT02', 2), ('BC2026_05', 'QN010', 'QT04', 2), ('BC2026_05', 'QN010', 'QT05', 1), ('BC2026_05', 'QN010', 'QT06', 1), ('BC2026_05', 'QN010', 'QT08', 1),
('BC2026_05', 'QN014', 'QT02', 2), ('BC2026_05', 'QN014', 'QT04', 2), ('BC2026_05', 'QN014', 'QT05', 1),
('BC2026_06', 'QN011', 'QT02', 2), ('BC2026_06', 'QN011', 'QT04', 2), ('BC2026_06', 'QN011', 'QT05', 1), ('BC2026_06', 'QN011', 'QT06', 1), ('BC2026_06', 'QN011', 'QT08', 1),
('BC2026_07', 'QN007', 'QT02', 2), ('BC2026_07', 'QN007', 'QT04', 2),
('BC2026_07', 'QN008', 'QT02', 2), ('BC2026_07', 'QN008', 'QT04', 2);
GO

/* 18. PhieuXuatKho (5 dòng) */
INSERT INTO dbo.PhieuXuatKho (MaPhieuXuat, MaKho, MaDotCapPhat, MaDonViNhan, NgayLap, NguoiLap, NguoiDuyet, NgayDuyet, NguoiXuat, NgayXuat, LoaiXuat, TrangThai) VALUES
('PX2025_001', 'KHO01', 'DOT2025_01', 'DD01', '2025-11-13T09:00:00', 'ND01', 'ND03', '2025-11-14T10:00:00', 'ND02', '2025-11-15T09:30:00', N'Theo đợt', N'Đã xuất kho'),
('PX2026_001', 'KHO01', 'DOT2026_01', NULL,   '2026-01-19T08:30:00', 'ND01', 'ND03', '2026-01-19T16:00:00', 'ND02', '2026-01-20T10:30:00', N'Theo đợt', N'Đã xuất kho'),
('PX2026_002', 'KHO01', 'DOT2026_02', NULL,   '2026-10-11T09:00:00', 'ND07', 'ND03', '2026-10-11T16:30:00', 'ND02', '2026-10-12T10:00:00', N'Theo đợt', N'Đã xuất kho'),
('PX2026_003', 'KHO01', NULL,         'DD03', '2026-11-05T14:00:00', 'ND01', 'ND03', '2026-11-05T14:45:00', 'ND02', '2026-11-05T15:15:00', N'Đột xuất', N'Đã xuất kho'),
('PX2026_004', 'KHO01', NULL,         'DD01', '2026-11-24T10:00:00', 'ND07', NULL,   NULL,                  NULL,   NULL,                  N'Cấp đổi',  N'Nháp');
GO

/* 19. ChiTietPhieuXuat (15 dòng) */
INSERT INTO dbo.ChiTietPhieuXuat (MaPhieuXuat, MaQuanTrang, SoLuong) VALUES
('PX2025_001', 'QT02', 4),  ('PX2025_001', 'QT04', 4),  ('PX2025_001', 'QT07', 2),
('PX2026_001', 'QT01', 12), ('PX2026_001', 'QT03', 6),  ('PX2026_001', 'QT06', 3), ('PX2026_001', 'QT07', 3),
('PX2026_002', 'QT02', 10), ('PX2026_002', 'QT04', 10), ('PX2026_002', 'QT05', 5), ('PX2026_002', 'QT06', 3), ('PX2026_002', 'QT08', 3),
('PX2026_003', 'QT02', 1),  ('PX2026_003', 'QT07', 2),
('PX2026_004', 'QT01', 1);
GO

/* 20. ChiTietPhieuXuat_QuanNhan (49 dòng) */
INSERT INTO dbo.ChiTietPhieuXuat_QuanNhan (MaPhieuXuat, MaQuanTrang, MaQuanNhan, MaKichCo, SoLuong) VALUES
('PX2025_001', 'QT02', 'QN007', 'KC_S4',  2), ('PX2025_001', 'QT02', 'QN008', 'KC_S4',  2),
('PX2025_001', 'QT04', 'QN007', 'KC_G41', 2), ('PX2025_001', 'QT04', 'QN008', 'KC_G41', 2),
('PX2025_001', 'QT07', 'QN007', 'KC_KAD', 1), ('PX2025_001', 'QT07', 'QN008', 'KC_KAD', 1),
('PX2026_001', 'QT01', 'QN001', 'KC_S5',  2), ('PX2026_001', 'QT01', 'QN002', 'KC_S5',  2), ('PX2026_001', 'QT01', 'QN003', 'KC_S5',  2),
('PX2026_001', 'QT01', 'QN004', 'KC_S4',  2), ('PX2026_001', 'QT01', 'QN005', 'KC_S4',  2), ('PX2026_001', 'QT01', 'QN006', 'KC_S4',  2),
('PX2026_001', 'QT03', 'QN001', 'KC_G42', 1), ('PX2026_001', 'QT03', 'QN002', 'KC_G42', 1), ('PX2026_001', 'QT03', 'QN003', 'KC_G42', 1),
('PX2026_001', 'QT03', 'QN004', 'KC_G41', 1), ('PX2026_001', 'QT03', 'QN005', 'KC_G41', 1), ('PX2026_001', 'QT03', 'QN006', 'KC_G41', 1),
('PX2026_001', 'QT06', 'QN001', 'KC_KAD', 1), ('PX2026_001', 'QT06', 'QN002', 'KC_KAD', 1), ('PX2026_001', 'QT06', 'QN003', 'KC_KAD', 1),
('PX2026_001', 'QT07', 'QN001', 'KC_KAD', 1), ('PX2026_001', 'QT07', 'QN002', 'KC_KAD', 1), ('PX2026_001', 'QT07', 'QN003', 'KC_KAD', 1),
('PX2026_002', 'QT02', 'QN009', 'KC_S5',  2), ('PX2026_002', 'QT02', 'QN010', 'KC_S5',  2), ('PX2026_002', 'QT02', 'QN011', 'KC_S4',  2),
('PX2026_002', 'QT02', 'QN013', 'KC_S4',  2), ('PX2026_002', 'QT02', 'QN014', 'KC_S5',  2),
('PX2026_002', 'QT04', 'QN009', 'KC_G42', 2), ('PX2026_002', 'QT04', 'QN010', 'KC_G42', 2), ('PX2026_002', 'QT04', 'QN011', 'KC_G41', 2),
('PX2026_002', 'QT04', 'QN013', 'KC_G41', 2), ('PX2026_002', 'QT04', 'QN014', 'KC_G42', 2),
('PX2026_002', 'QT05', 'QN009', 'KC_M58', 1), ('PX2026_002', 'QT05', 'QN010', 'KC_M58', 1), ('PX2026_002', 'QT05', 'QN011', 'KC_M57', 1),
('PX2026_002', 'QT05', 'QN013', 'KC_M57', 1), ('PX2026_002', 'QT05', 'QN014', 'KC_M58', 1),
('PX2026_002', 'QT06', 'QN009', 'KC_KAD', 1), ('PX2026_002', 'QT06', 'QN010', 'KC_KAD', 1), ('PX2026_002', 'QT06', 'QN011', 'KC_KAD', 1),
('PX2026_002', 'QT08', 'QN009', 'KC_KAD', 1), ('PX2026_002', 'QT08', 'QN010', 'KC_KAD', 1), ('PX2026_002', 'QT08', 'QN011', 'KC_KAD', 1),
('PX2026_003', 'QT02', 'QN006', 'KC_S4',  1), ('PX2026_003', 'QT07', 'QN006', 'KC_KAD', 1), ('PX2026_003', 'QT07', 'QN011', 'KC_KAD', 1),
('PX2026_004', 'QT01', 'QN004', 'KC_S4',  1);
GO

/* 21. CapPhatCaNhan (47 dòng; đúng 8 cột theo Phương án A BCNF) */
INSERT INTO dbo.CapPhatCaNhan (MaCapPhat, MaPhieuXuat, MaQuanTrang, MaQuanNhan, SoLuong, NgayNhan, HanSuDung, TrangThaiSuDung) VALUES
('CP0001', 'PX2025_001', 'QT02', 'QN007', 2, '2025-11-15', '2026-11-15', N'Đang sử dụng'),
('CP0002', 'PX2025_001', 'QT02', 'QN008', 2, '2025-11-15', '2026-11-15', N'Đang sử dụng'),
('CP0003', 'PX2025_001', 'QT04', 'QN007', 2, '2025-11-15', '2026-11-15', N'Đang sử dụng'),
('CP0004', 'PX2025_001', 'QT04', 'QN008', 2, '2025-11-15', '2026-11-15', N'Đang sử dụng'),
('CP0005', 'PX2025_001', 'QT07', 'QN007', 1, '2025-11-15', '2027-11-15', N'Đang sử dụng'),
('CP0006', 'PX2025_001', 'QT07', 'QN008', 1, '2025-11-15', '2027-11-15', N'Đang sử dụng'),
('CP0007', 'PX2026_001', 'QT01', 'QN001', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0008', 'PX2026_001', 'QT01', 'QN001', 1, '2026-01-22', '2028-01-22', N'Đang sử dụng'),
('CP0009', 'PX2026_001', 'QT01', 'QN002', 2, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0010', 'PX2026_001', 'QT01', 'QN003', 2, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0011', 'PX2026_001', 'QT01', 'QN004', 2, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0012', 'PX2026_001', 'QT01', 'QN005', 2, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0013', 'PX2026_001', 'QT01', 'QN006', 2, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0014', 'PX2026_001', 'QT03', 'QN001', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0015', 'PX2026_001', 'QT03', 'QN002', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0016', 'PX2026_001', 'QT03', 'QN003', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0017', 'PX2026_001', 'QT03', 'QN004', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0018', 'PX2026_001', 'QT03', 'QN005', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0019', 'PX2026_001', 'QT03', 'QN006', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0020', 'PX2026_001', 'QT06', 'QN001', 1, '2026-01-20', '2029-01-20', N'Đang sử dụng'),
('CP0021', 'PX2026_001', 'QT06', 'QN002', 1, '2026-01-20', '2029-01-20', N'Đang sử dụng'),
('CP0022', 'PX2026_001', 'QT06', 'QN003', 1, '2026-01-20', '2029-01-20', N'Đang sử dụng'),
('CP0023', 'PX2026_001', 'QT07', 'QN001', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0024', 'PX2026_001', 'QT07', 'QN002', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0025', 'PX2026_001', 'QT07', 'QN003', 1, '2026-01-20', '2028-01-20', N'Đang sử dụng'),
('CP0026', 'PX2026_002', 'QT02', 'QN009', 2, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0027', 'PX2026_002', 'QT02', 'QN010', 2, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0028', 'PX2026_002', 'QT02', 'QN011', 2, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0029', 'PX2026_002', 'QT02', 'QN013', 2, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0030', 'PX2026_002', 'QT02', 'QN014', 1, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0031', 'PX2026_002', 'QT04', 'QN009', 2, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0032', 'PX2026_002', 'QT04', 'QN010', 2, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0033', 'PX2026_002', 'QT04', 'QN011', 2, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0034', 'PX2026_002', 'QT04', 'QN013', 2, '2026-10-12', '2027-10-12', N'Đang sử dụng'),
('CP0035', 'PX2026_002', 'QT05', 'QN009', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0036', 'PX2026_002', 'QT05', 'QN010', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0037', 'PX2026_002', 'QT05', 'QN011', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0038', 'PX2026_002', 'QT05', 'QN013', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0039', 'PX2026_002', 'QT06', 'QN009', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0040', 'PX2026_002', 'QT06', 'QN010', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0041', 'PX2026_002', 'QT06', 'QN011', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0042', 'PX2026_002', 'QT08', 'QN009', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0043', 'PX2026_002', 'QT08', 'QN010', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0044', 'PX2026_002', 'QT08', 'QN011', 1, '2026-10-12', '2028-10-12', N'Đang sử dụng'),
('CP0045', 'PX2026_003', 'QT02', 'QN006', 1, '2026-11-05', '2028-11-05', N'Đang sử dụng'),
('CP0046', 'PX2026_003', 'QT07', 'QN006', 1, '2026-11-05', '2027-11-05', N'Đang sử dụng'),
('CP0047', 'PX2026_003', 'QT07', 'QN011', 1, '2026-11-05', '2028-11-05', N'Đang sử dụng');
GO

/* 22. TonKho (15 dòng, khớp tuyệt đối TongNhap - TongXuat) */
INSERT INTO dbo.TonKho (MaKho, MaQuanTrang, MaKichCo, SoLuong) VALUES
('KHO01', 'QT01', 'KC_S4',  14),
('KHO01', 'QT01', 'KC_S5',  19),
('KHO01', 'QT02', 'KC_S3',  20),
('KHO01', 'QT02', 'KC_S4',  51),
('KHO01', 'QT02', 'KC_S5',  34),
('KHO01', 'QT03', 'KC_G41', 12),
('KHO01', 'QT03', 'KC_G42', 12),
('KHO01', 'QT04', 'KC_G40', 20),
('KHO01', 'QT04', 'KC_G41', 32),
('KHO01', 'QT04', 'KC_G42', 19),
('KHO01', 'QT05', 'KC_M57', 23),
('KHO01', 'QT05', 'KC_M58', 22),
('KHO01', 'QT06', 'KC_KAD', 49),
('KHO01', 'QT07', 'KC_KAD', 53),
('KHO01', 'QT08', 'KC_KAD', 42);
GO

PRINT N'[OK] Đã nạp dữ liệu mẫu thuần (INSERT INTO) cho toàn bộ 22 bảng BCNF.';
GO
