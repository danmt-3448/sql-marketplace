-- Bài 1 — Màn hình tìm kiếm và phân trang


-- (a) tin available thuộc danh mục category_id = 2, giá từ 500.000 đến 5.000.000, sắp xếp giá tăng dần;
select * from posts 
where status = 'available' and category_id = 2 and price between 500000 and 5000000
order by price asc;

-- (b) tìm tin theo từ khóa trong tiêu đề, không phân biệt hoa thường;
select * from posts 
where title ilike '%xe đạp%';

-- (c) danh sách tin chưa có mô tả;
select * from posts where description is null;

-- (d) trang thứ 3 với pageSize = 10 của danh sách tin available, tin mới nhất trước, thứ tự ổn định khi created_at trùng nhau;
select * from posts 
where status = 'available'
order by created_at desc, id desc
limit 10 offset 20;

-- (e) chạy tiếp trang 1 và trang 2 của cùng truy vấn (d).
select * from posts 
where status = 'available'
order by created_at desc, id desc
limit 10 offset 0;

select * from posts 
where status = 'available'
order by created_at desc, id desc
limit 10 offset 10;

-- Bài 2 — Bảng thống kê
-- (a) số tin đăng theo từng trạng thái; 
select status, count(*) as total from posts group by status;

-- (b) doanh thu (SUM(amount)) của các đơn completed theo từng tháng; 
select date_trunc('month', create_at) as thang, sum(amount) as revenue 
from orders where status = 'completed' group by thang order by thang;

-- (c) các danh mục có trên 70 tin đang bán; 
select c.id, c.name from posts p  
join categories c on p.category_id  = c.id 
where status = 'available'
group  by c.id, c.name
having count(*) > 70;

-- (d) điểm trung bình stars của từng người bán, tính từ bảng reviews theo reviewee_id.
with rating_avg as (
	select r.reviewee_id, round(avg(r.stars),1) as avg_starts
	from reviews r
	group by r.reviewee_id 
)
select u.name, u.email , u.rating  
from users u
join rating_avg on u.id = reviewee_id
order by rating_avg.avg_starts desc


-- Bài 3 — Báo cáo bằng CTE và xếp hạng
-- (a) Dùng WITH xây CTE seller_revenue tính doanh thu đơn completed theo người bán, rồi ghép tên người bán, lọc doanh thu trên 20 triệu và sắp xếp giảm dần. 
with seller_revenue as (
	select p.seller_id , sum(o.amount) as total_amount
	from orders o
	join posts p on p.id  = o.post_id 
	where o.status = 'completed'  
	group by p.seller_id
)
select u.name, sr.total_amount 
from users u
join seller_revenue sr on sr.seller_id  = u.id 
where sr.total_amount > 20000000
order by sr.total_amount desc 

-- (b) Xếp hạng người bán theo rating giảm dần bằng cả RANK() và ROW_NUMBER() trong cùng một truy vấn. 
select name, rating,
 rank() over(order by rating desc) as rank, 
 row_number() over(order by rating desc) as oder
from users;

-- (c) Lấy 3 tin mới nhất của mỗi danh mục bằng ROW_NUMBER() OVER (PARTITION BY ...).
with top_3 as (
	select *, 
		row_number() over(partition by category_id  order by created_at  desc ) as rn
	from  posts 
)
select *
from top_3
where top_3.rn <= 3
