-- Bài 1 — Đọc EXPLAIN, thêm chỉ mục và đo lại
-- (a) Chạy EXPLAIN cho ba truy vấn lọc posts theo seller_id = 555, theo category_id = 3 và theo id = 12345; ghi lại loại scan, cost và rows của từng truy vấn. 
explain analyze select * from posts where seller_id = 555;
explain analyze select * from posts where category_id = 3;
explain analyze select * from posts where id = 12345;

-- (b) Tạo chỉ mục cho seller_id, chạy lại truy vấn đầu và so sánh. 
CREATE INDEX idx_posts_seller_price
  ON posts (seller_id)
-- sau khi tạo index time execute giảm 76 lần

-- (c) Tạo chỉ mục cho category_id, chạy lại truy vấn thứ hai và so sánh. 
CREATE INDEX idx_posts_category
  ON posts (category_id);
-- sau khi tạo index time execute giảm 4 lần

-- (d) Giải thích 2–3 câu vì sao mức cải thiện của hai chỉ mục chênh nhau nhiều.
--  Cặp seller_id: 1a1 → 1b 
-- 1a1 chưa có index đùng seq scan, Rows Removed by Filter: 66629 là db phải đọc qua nhiêu đó dòng nên lâu
-- 1b có index, db chỉ cần đụng vào 112 hàng là xong 

--  Cặp seller_id: 1a2 → 1c 
-- 1a2 chưa có index đùng seq scan, rows khớp = 25.067, Rows Removed by Filter: 175128 là db phải đọc qua nhiêu đó dòng nên lâu
-- 1c tuy có index nhưng catory chiếm tới ~25.000 trong 200.000 hàng nên chỉ có thể nhanh hơn 4 lần 




-- Bài 2 — Chỉ mục cho trang "tin đăng của tôi" Trang này lọc theo seller_id và sắp xếp created_at DESC, lấy 20 tin. 
select * from posts where seller_id = 339
order by created_at desc 
limit 20
-- (a) Chạy EXPLAIN ANALYZE với chỉ mục hiện có và tìm bước Sort trong kế hoạch. 
EXPLAIN ANALYZE select * from posts 
where seller_id = 339
order by created_at desc 
limit 20
-- kế hoạch có bước Sort (dòng 2, Sort Key: created_at DESC)

-- (b) Đề xuất và tạo chỉ mục phù hợp cho cả điều kiện lọc lẫn thứ tự sắp xếp, rồi đo lại. 
CREATE INDEX idx_posts_seller_created
    ON posts (seller_id, created_at DESC);

EXPLAIN ANALYZE select * from posts 
where seller_id = 339
limit 20

-- (c) Nêu 1–2 câu về đánh đổi khi thêm chỉ mục này, xét tới thao tác đăng tin mới.
-- tốc độ truy nhanh hơn gấp 2-4 lần, nhưng tốn thêm ỗ đĩa và mỗi khi upsert tin mới sẽ chậm hơn





-- Bài 3 — Composite index và covering index
-- (a) Tạo INDEX (seller_id, status) rồi kiểm bằng EXPLAIN ba truy vấn: lọc cả hai cột, chỉ lọc seller_id, chỉ lọc status.
create index idx_posts_seller_status on posts (seller_id, status)
EXPLAIN ANALYZE select * from posts where seller_id = 339 and status = 'available'
EXPLAIN ANALYZE select * from posts where seller_id = 339
EXPLAIN ANALYZE select * from posts where status = 'available'

-- (b) Với truy vấn chỉ lấy seller_id, price, tạo chỉ mục (seller_id) INCLUDE (price), chạy VACUUM posts, rồi xác nhận kế hoạch.
CREATE INDEX idx_posts_seller_price 
  ON posts (seller_id)  INCLUDE (price)
 VACUUM posts
 
explain analyze select * from posts where seller_id = 555;

--Bài 4 — Hai vấn đề sinh từ tầng ứng dụng
-- const posts = await db.query('SELECT * FROM posts LIMIT 20');   // 1
-- for (const p of posts) {
--   p.seller = await db.query(                                   // + N
--     'SELECT name FROM users WHERE id = $1', [p.seller_id]);
-- }
-- (a) N+1: với đoạn mã ở trang Bài toán N+1, chỉ ra tổng số truy vấn gửi tới database, viết một truy vấn SQL thay thế toàn bộ vòng lặp, và mô tả một câu vấn đề này xuất hiện thế nào khi dùng ORM ở học phần NestJS. 

SELECT p.id, p.title, u.name AS seller_name
FROM posts p
JOIN users AS u ON p.seller_id = u.id
LIMIT 20;
-- N+1 xuất hiện ngầm vì mỗi lần truy cập quan hệ như post.seller.name trong vòng lặp, ORM tự bắn thêm một truy vấn con để nạp dữ liệu (lazy loading), nên lấy 20 bài viết thành 21 truy vấn.

--(b) Keyset pagination: tạo chỉ mục (created_at DESC, id DESC), đo EXPLAIN ANALYZE cho LIMIT 20 OFFSET 100000, rồi lấy mốc (created_at, id) của hàng cuối trang đó viết phiên bản keyset và đo lại.
create index idex_posts_created_at_id on posts (created_at, id) 

SELECT id, title, created_at FROM posts
ORDER BY created_at DESC
LIMIT 20 offset 100000; 

SELECT id, title, created_at FROM posts
WHERE (created_at, id) < ('2025-09-25 02:07:50+00', 22554)
ORDER BY created_at DESC, id DESC
LIMIT 20;