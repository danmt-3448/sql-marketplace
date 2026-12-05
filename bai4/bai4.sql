-- ============================================================
-- Bài 4 — Transaction, khóa hàng (FOR UPDATE), lost update
-- ============================================================

-- Bài 1 — Thao tác ghi với RETURNING
-- (a) INSERT một tin đăng mới, dùng RETURNING lấy về id và created_at.
INSERT INTO posts (title, price, seller_id, category_id)
VALUES ('Tên sản phẩm', 100000, 1, 1)
RETURNING id, created_at;

-- (b) UPDATE hạ giá tin đó 10%.
UPDATE posts SET price = price * 90 / 100 WHERE id = 1003;

SELECT * FROM posts WHERE id = 1003;

-- (c) DELETE chính tin đó, dùng RETURNING xác nhận hàng đã xóa.
DELETE FROM posts WHERE id = 1003 RETURNING id, title;


-- Bài 2 — Transaction cho nghiệp vụ nhiều bước
-- (a) Hoàn tất đơn id = 61: đổi đơn sang completed và tin tương ứng sang sold.
BEGIN;
    UPDATE orders SET status = 'completed' WHERE id = 61;
    UPDATE posts  SET status = 'sold'      WHERE id = 61;
COMMIT;

-- (b) Phiên bản có một lệnh sai → dùng ROLLBACK hủy toàn bộ.
BEGIN;
    UPDATE orders SET status = 'confirmed'  WHERE id = 61;
    UPDATE posts  SET status = 'avaiblable' WHERE id = 61;  -- sai giá trị → vi phạm CHECK
ROLLBACK;

-- (c) Ba nghiệp vụ — nghiệp vụ nào cần transaction?
-- 1. đổi tiêu đề
UPDATE posts SET title = 'changed title' WHERE id = 451;

-- 3. ghi đánh giá mới
INSERT INTO reviews (order_id, reviewer_id, reviewee_id, stars, comment)
VALUES (401, 57, 104, 5, 'Giao dịch tốt, hàng đúng mô tả.');

-- (d) Transaction cho nghiệp vụ hủy đơn (= nghiệp vụ 2 ở trên).
BEGIN;
    UPDATE orders SET status = 'cancelled' WHERE id = 1;
    UPDATE posts  SET status = 'available'
    WHERE id = (SELECT post_id FROM orders WHERE id = 1);
COMMIT;


-- Bài 3 — Hai phiên song song: lost update và khóa hàng
-- Mở HAI cửa sổ SQL (hai phiên) cho cả ba yêu cầu.

-- (a) Tái hiện lost update: tin giá > 1 triệu (id = 2, giá 12.720.000).
--     Hai phiên cùng đọc price, mỗi phiên tự tính rồi ghi lại SỐ CỤ THỂ.
-- --- Cửa sổ 1 ---
BEGIN;
    SELECT price FROM posts WHERE id = 2;            -- đọc 12720000
    -- >>> DỪNG, chưa COMMIT, sang cửa sổ 2 <<<

-- --- Cửa sổ 2 (chạy khi cửa sổ 1 chưa commit) ---
BEGIN;
    SELECT price FROM posts WHERE id = 2;            -- cũng đọc 12720000
    UPDATE posts SET price = 12620000 WHERE id = 2;  -- tự gõ 12720000 - 100000
COMMIT;

-- --- Quay lại cửa sổ 1 ---
    UPDATE posts SET price = 12620000 WHERE id = 2;  -- cũng ghi số cũ đã tính
COMMIT;
-- Kết quả: giá cuối 12.620.000 (chỉ giảm 1 lần), đáng lẽ 12.520.000 → mất 100.000.

-- Cách viết KHÔNG mất cập nhật: tính ngay trong câu UPDATE.
-- price - 100000 được đọc lại lúc ghi, dưới khóa hàng, nên phiên sau luôn
-- thấy giá mới nhất → hai lần giảm cộng dồn đủ.
BEGIN;
    UPDATE posts SET price = price - 100000 WHERE id = 2;
COMMIT;

-- (b) Đặt mua tin available chưa có đơn (id = 500), có SELECT ... FOR UPDATE.
--     Chạy đồng thời ở hai phiên: chỉ một phiên tạo được đơn.
BEGIN;
    SELECT status FROM posts WHERE id = 500 FOR UPDATE;  
    INSERT INTO orders (post_id, buyer_id, amount, status)
    SELECT 500, 42, price, 'pending'
    FROM posts WHERE id = 500 AND status = 'available'; 
    UPDATE posts SET status = 'reserved' WHERE id = 500;
COMMIT;

-- (c) Đặt lại trạng thái ban đầu rồi chạy lại (b) KHÔNG dùng FOR UPDATE.
-- reset tin 500 về available cho sạch
DELETE FROM orders WHERE post_id = 500;
UPDATE posts SET status = 'available' WHERE id = 500;

BEGIN;
    INSERT INTO orders (post_id, buyer_id, amount, status)
    SELECT 500, 42, price, 'pending'
    FROM posts WHERE id = 500 AND status = 'available';
    UPDATE posts SET status = 'reserved' WHERE id = 500;
COMMIT;
