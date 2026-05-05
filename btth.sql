create database session10_csdl;

use session10_csdl;

-- tạo bảng bệnh nhân
create table patients (
    patient_id char(5) primary key,
    full_name varchar(100) not null,
    admission_time datetime default current_timestamp
);

-- tạo bảng nhật ký chỉ số sinh tồn
create table vitals_logs (
    log_id int auto_increment primary key,
    patient_id char(5),
    heart_rate int check (heart_rate > 0 or heart_rate is null),
    blood_pressure varchar(10),
    record_time datetime default current_timestamp,
    foreign key (patient_id) references patients(patient_id)
);
-- chèn 50 bệnh nhân
insert into patients (patient_id, full_name) values
('bn001', 'nguyen van a'), ('bn002', 'tran thi b'), ('bn003', 'le van c'), ('bn004', 'pham thi d'), ('bn005', 'hoang van e'),
('bn006', 'huynh thi f'), ('bn007', 'phan van g'), ('bn008', 'vu thi h'), ('bn009', 'dang van i'), ('bn010', 'bui thi k'),
('bn011', 'do van l'), ('bn012', 'ngo thi m'), ('bn013', 'ly van n'), ('bn014', 'duong thi o'), ('bn015', 'lam van p'),
('bn016', 'trinh thi q'), ('bn017', 'mai van r'), ('bn018', 'dao thi s'), ('bn019', 'luong van t'), ('bn020', 'dinh thi u'),
('bn021', 'truong van v'), ('bn022', 'nguyen thi x'), ('bn023', 'tran van y'), ('bn024', 'le thi z'), ('bn025', 'pham van an'),
('bn026', 'hoang thi binh'), ('bn027', 'huynh van chien'), ('bn028', 'phan thi dung'), ('bn029', 'vu van em'), ('bn030', 'dang thi giang'),
('bn031', 'bui van hoa'), ('bn032', 'do thi huong'), ('bn033', 'ngo van kiet'), ('bn034', 'ly thi lan'), ('bn035', 'duong van minh'),
('bn036', 'lam thi ngoc'), ('bn037', 'trinh van oai'), ('bn038', 'mai thi phuong'), ('bn039', 'dao van quan'), ('bn040', 'luong thi son'),
('bn041', 'dinh van tam'), ('bn042', 'truong thi uyen'), ('bn043', 'nguyen van vinh'), ('bn044', 'tran thi xuan'), ('bn045', 'le van yen'),
('bn046', 'pham thi anh'), ('bn047', 'hoang van bac'), ('bn048', 'huynh thi cuc'), ('bn049', 'phan van danh'), ('bn050', 'vu thi hanh');

-- chèn 50 bản ghi nhật ký (có chứa null để test)
insert into vitals_logs (patient_id, heart_rate, blood_pressure, record_time) values
('bn001', 75, '120/80', now()), ('bn002', 82, '125/85', now()),
('bn003', 45, '90/60', now()),  -- critical (nhịp thấp)
('bn004', 130, '150/95', now()), -- critical (nhịp cao)
('bn005', 72, '118/78', now());

-- chèn tiếp các bản ghi bình thường bn006 -> bn040
-- [vắn tắt để bạn chạy nhanh]
insert into vitals_logs (patient_id, heart_rate, blood_pressure, record_time)
select concat('bn', lpad(n, 3, '0')), 70 + (n % 20), '120/80', now()
from (select a.n + b.n * 10 + 6 as n from (select 0 as n union select 1 union select 2 union select 3 union select 4 union select 5 union select 6 union select 7 union select 8 union select 9) a cross join (select 0 as n union select 1 union select 2 union select 3) b) numbers
where n <= 40;

-- quan trọng: chèn các dòng có giá trị null để kiểm tra view (bn041 -> bn050)
insert into vitals_logs (patient_id, heart_rate, blood_pressure, record_time) values
('bn041', null, null, now()),
('bn042', null, null, now()),
('bn043', null, null, now()),
('bn044', null, null, now()),
('bn045', null, null, now()),
('bn046', null, null, now()),
('bn047', null, null, now()),
('bn048', null, null, now()),
('bn049', null, null, now()),
('bn050', null, null, now());

-- tạo composite index để tối ưu tốc độ lọc dữ liệu mới nhất
create index idx_patient_id_record_time
on vitals_logs (patient_id, record_time);

create view er_dashboard_view as
select 
    p.patient_id,
    p.full_name,
    -- sử dụng is null thay cho coalesce cho nhịp tim
    case 
        when v.heart_rate is null then 'pending'
        else cast(v.heart_rate as char)
    end as heart_rate,
    -- sử dụng is null thay cho coalesce cho huyết áp
    case 
        when v.blood_pressure is null then 'pending'
        else v.blood_pressure
    end as blood_pressure,
    v.record_time as last_update,
    -- phân loại mức độ khẩn cấp (urgency_level)
    case 
        when v.heart_rate is null then 'pending'
        when v.heart_rate > 120 or v.heart_rate < 50 then 'critical'
        else 'stable'
    end as urgency_level
from patients p
left join (
    -- lấy bản ghi mới nhất của từng bệnh nhân để dashboard không bị chậm
    select v1.*
    from vitals_logs v1
    where v1.record_time = (
        select max(v2.record_time)
        from vitals_logs v2
        where v2.patient_id = v1.patient_id
    )
) v on p.patient_id = v.patient_id;

select * from er_dashboard_view;

set sql_safe_updates = 0;
update er_dashboard_view 
set heart_rate = '90' 
where patient_id = 'bn001';