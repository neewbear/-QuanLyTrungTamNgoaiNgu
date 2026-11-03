-- Du lieu mau co ban.
INSERT INTO mon_hoc (ten,mo_ta) VALUES
('Tieng Anh','Chuong trinh tieng Anh'),
('Tin hoc','Chuong trinh tin hoc')
ON CONFLICT (ten) DO NOTHING;

INSERT INTO khoa_hoc (mon_id,ten,trinh_do,so_buoi,hoc_phi)
SELECT id,'Tieng Anh giao tiep co ban','Co ban',24,3000000 FROM mon_hoc WHERE ten='Tieng Anh'
ON CONFLICT DO NOTHING;

INSERT INTO phong_hoc (ten,suc_chua) VALUES
('Phong 101',25),('Phong 102',25),('Phong Lab 1',30)
ON CONFLICT (ten) DO NOTHING;
