JOIN nhiều bảng
SELECT
    o.id,
    o.amount,
    o.status,
    p.title,
    c.name AS category_name,
    ub.name AS buyer_name,
    us.name AS seller_name
FROM
    orders o
    JOIN posts p ON p.id = o.post_id
    JOIN categories c ON c.id = p.category_id
    JOIN users ub ON ub.id = o.buyer_id
    JOIN users us ON us.id = p.seller_id
ORDER BY
    o.created_at DESC;

--JOIN một bảng nhiều lần và self-join
-- Cặp tin cùng người bán, cùng danh mục, chênh giá trên 3 lần
SELECT
    c.name AS danh_muc,
    u.name AS nguoi_ban,
    a.title AS tin_dat,
    a.price AS gia_dat,
    b.title AS tin_re,
    b.price AS gia_re
FROM
    posts a
    JOIN posts b ON b.seller_id = a.seller_id
    AND b.category_id = a.category_id
    AND b.id > a.id -- tránh tự ghép và lặp cặp
    JOIN categories c ON a.category_id = c.id
    JOIN users u ON u.id = a.seller_id
WHERE
    a.price > b.price * 3;

-- Anti-join — tìm hàng không có liên kết
-- Cách 1: NOT EXISTS
SELECT
    p.id,
    p.title
FROM
    posts p
WHERE
    p.status = 'available'
    AND NOT EXISTS (
        SELECT
            1
        FROM
            orders o
        WHERE
            o.post_id = p.id
    );

-- Cách 2: LEFT JOIN ... IS NULL
SELECT
    p.id,
    p.title
FROM
    posts p
    LEFT JOIN orders o ON o.post_id = p.id
WHERE
    p.status = 'available'
    AND o.id IS NULL;

-- JOIN so với subquery
-- Chỉ lọc → subquery không tương quan là đủ
SELECT
    p.id,
    p.title
FROM
    posts p
WHERE
    p.category_id IN (
        SELECT
            c.id
        FROM
            categories c
        WHERE
            c.slug = 'xe-co'
    );

-- Cần hiển thị thêm tên danh mục → phải JOIN
SELECT
    p.id,
    p.title,
    c.name AS category_name
FROM
    posts p
    JOIN categories c ON c.id = p.category_id
WHERE
    c.slug = 'xe-co';

--Bẫy hay gặp: JOIN nhân bản hàng khi chỉ muốn lọc
-- Số hàng kết quả của JOIN phụ thuộc số hàng khớp bên phải, không phụ thuộc việc SELECT chọn cột bảng nào.
-- SAI Ý ĐỒ: tin có 3 đơn sẽ xuất hiện 3 lần
SELECT
    p.id,
    p.title
FROM
    posts p
    JOIN orders o ON o.post_id = p.id;

-- ĐÚNG: mỗi tin tối đa một hàng
SELECT
    p.id,
    p.title
FROM
    posts p
WHERE
    EXISTS (
        SELECT
            1
        FROM
            orders o
        WHERE
            o.post_id = p.id
    );

-- Bài 1 — Màn hình danh sách tin và lịch sử đơn hàng
-- (a) Trang danh sách: 20 tin available mới nhất, mỗi hàng gồm tiêu đề, giá, tên danh mục, tên người bán và rating của người bán — kết nối posts, categories, users. 
select
    p.title,
    p.price,
    c.name,
    u."name",
    u.rating
from
    posts p
    join categories c on p.category_id = c.id
    join users u on p.seller_id = u.id
where
    p.status = 'available'
order by
    p.created_at desc
limit
    20 -- (b) Bỏ LIMIT và đếm số hàng. 
select
    count(*)
from
    posts p
    join categories c on p.category_id = c.id
    join users u on p.seller_id = u.id
where
    p.status = 'available';

-- (c) Trang lịch sử đơn của một người mua (chọn một buyer_id có đơn trong dữ liệu): mã đơn, trạng thái, số tiền, tiêu đề tin, tên danh mục — kết nối orders, posts, categories, đơn mới nhất trước.
select
    o.id as ma_don,
    o.status as trang_thai,
    o.amount as so_tien,
    p.title as tieu_de,
    c.name as danh_muc
from
    orders o
    join posts p on p.id = o.post_id
    join categories c on p.category_id = c.id
where
    o.buyer_id = 38
order by
    o.created_at desc;

-- (d) Đối chiếu 2 hàng của (c) với dữ liệu gốc bằng truy vấn từng bảng theo id.
--Bài 2 — LEFT JOIN và vị trí điều kiện lọc
--(a) Viết truy vấn trả về toàn bộ tin kèm tổng số đơn của mỗi tin.
select
    p.id,
    p.title,
    count(o.id) as so_don
from
    posts p
    left join orders o on o.post_id = p.id
group by
    p.id,
    p.title
order by
    p.id;

--(b) Bổ sung cột số đơn completed, đặt điều kiện trạng thái trong ON. 
select
    p.id,
    p.title,
    count(distinct o_all.id) as tong_don,
    count(distinct o_cpl.id) as so_don_completed 
from
    posts p
    left join orders o_all on o_all.post_id = p.id 
    left join orders o_cpl on o_cpl.post_id = p.id
    and o_cpl.status = 'completed' -
group by
    p.id,
    p.title;

--(c) Viết lại phiên bản đặt đúng điều kiện đó trong WHERE và so sánh số hàng của hai phiên bản.
select
    p.id,
    p.title,
    count(distinct o_all.id) as tong_don,
    count(distinct o_cpl.id) as so_don_completed
from
    posts p
    left join orders o_all on o_all.post_id = p.id
    left join orders o_cpl on o_cpl.post_id = p.id
where
    o_cpl.status = 'completed'
group by
    p.id,
    p.title;


--Bài 3 — JOIN một bảng nhiều lần và anti-join
--(a) Trang đánh giá: 20 đánh giá mới nhất gồm số sao, nhận xét, tên người viết và tên người được đánh giá (users JOIN hai lần).
select r.stars, r.comment, ur.name as nguoi_viet, ue.name as nguoi_duoc_danh_gia
from reviews r
join users ur on ur.id = r.reviewer_id
join users ue on ue.id = r.reviewee_id
order by r.created_at desc
limit 20;
--(b) Tin available chưa từng có đơn nào — viết bằng cả NOT EXISTS và LEFT JOIN ... IS NULL. 
select p.id, p.title
from posts p
where p.status = 'available'           -- ⬅️ THIEU dong nay
  and not exists(
	select 1
	from orders o
	where o.post_id = p.id
)

select p.id, p.title
from posts p
left join orders o on o.post_id = p.id 
where o.post_id is null and p.status = 'available'

--(c) Người dùng chưa từng đặt mua đơn nào; viết thêm một phiên bản bằng NOT IN với subquery SELECT buyer_id FROM orders, rồi giải thích 2–3 câu vì sao trên dữ liệu mẫu kết quả vẫn đúng và khi nào thì NOT IN cho kết quả sai.
select u.id, u.name
from users u
where not exists(
    select 1
    from orders o
    where o.buyer_id = u.id
)

select u.id, u.name
from users u
where u.id not in (
    select o.buyer_id
    from orders o
)
-- vì:  NOT IN sai khi buyer có giá trị null, hiện tại đúng vì dữ liệu mẫu không có buyer_id null
