-- Bài 1 — Ba bảng cốt lõi và ràng buộc
-- a)
CREATE TABLE users(
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    rating DECIMAL(3,2) DEFAULT 0
); 

CREATE TABLE categories(
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE posts (
    id BIGSERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    status VARCHAR(20) DEFAULT 'available' NOT NULL CHECK (status IN ('available', 'reserved', 'sold')),
    seller_id BIGINT REFERENCES users(id) ON DELETE NO ACTION,
    category_id BIGINT REFERENCES categories(id) ON DELETE NO ACTION,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    price DECIMAL(10,2) NOT NULL CHECK (price > 0)
);

-- b)

INSERT INTO users (name, email, rating) VALUES
('Nguyen Van A', 'nguyenvana@example.com', 4.5),
('Nguyen Van B', 'nguyenvanb@example.com', 4.0),
('Nguyen Van C', 'nguyenvanc@example.com', 4.2);


insert into categories (name, slug) values
('Electronics', 'electronics'),
('Books', 'books'),
('Clothing', 'clothing');

insert into posts (title, status, seller_id, category_id, price) values
('iPhone 18', 'available', 1, 1, 799.99),
('MacBook Pro', 'reserved', 2, 1, 1299.99),
('Harry Potter Book Set', 'sold', 3, 2, 59.99),
('T-shirt', 'available', 1, 3, 19.99);


-- c)
alter table users add constraint users_rating_check check (rating >= 0 and rating <= 5);

alter table posts add column description TEXT;


-- test validate constraint
INSERT INTO users (name, email, rating) VALUES
('Nguyen Van A', 'nguyenvana@example.com', 2);

update posts set price = -5000 where id = 2;

-- Bài 2 — Sửa thiết kế vi phạm chuẩn hóa
-- Init tables for orders_flat
CREATE TABLE orders_flat (
  id           BIGSERIAL PRIMARY KEY,
  post_title   VARCHAR(200),
  seller_name  VARCHAR(100),
  seller_email VARCHAR(255),
  image_urls   TEXT,        -- 'a.jpg, b.jpg, c.jpg'
  status       VARCHAR(20)
);

-- a) 
--   + field image_urls ở TEXT nên có thể lưu nhiều URL ảnh, ví dụ: 'a.jpg, b.jpg, c.jpg'. vi phạm lỗi 1NF
--   + field seller_name, seller_email phải được tách ra thành bảng riêng lỗi 3NF, khó khăn khi cập nhật thông tin seller

-- b) DDL thay thế: chỉ cần orders + post_images
create table orders (
    id BIGSERIAL primary key,
    post_id BIGINT references posts(id) on delete no action,
    buyer_id BIGINT references users(id) on delete no action,
    amount DECIMAL(10,2) not null check (amount > 0),
    status VARCHAR(20) default 'pending' not null check (status in ('pending', 'completed', 'cancelled')),
    created_at TIMESTAMP default current_timestamp
);

create table post_images (
    id BIGSERIAL primary key,
    post_id BIGINT references posts(id) on delete cascade,
    image_url VARCHAR(255) not null
);


insert into orders (post_id, buyer_id, amount, status) values
(2, 2, 799.99, 'completed'),
(3, 3, 1299.99, 'pending'),
(4, 1, 59.99, 'cancelled');

insert into post_images (post_id, image_url) values
(2, 'iphone18_1.jpg'),
(2, 'iphone18_2.jpg'),
(2, 'macbookpro_1.jpg'),
(3, 'harrypotter_1.jpg'),
(4, 'tshirt_1.jpg');

-- Yêu cầu kiểm chứng
SELECT * FROM post_images WHERE post_id = 1;
SELECT * FROM posts WHERE id = 1;


select * from orders;
select * from post_images;
insert into post_images (post_id, image_url) values
(1, 'iphone18_1.jpg'),
(1, 'iphone18_2.jpg'),
(1, 'macbookpro_1.jpg');

-- Bài 3 — Ràng buộc có điều kiện
-- a)  Thêm bảng reviews (order_id, reviewer_id, reviewee_id, stars, created_at) với stars trong khoảng 1–5 và mỗi đơn chỉ một đánh giá (QT6).
create table reviews(
    order_id BIGINT primary key references orders(id) on delete no action,
    reviewer_id BIGINT references users(id) on delete no action,
    reviewee_id BIGINT references users(id) on delete no action,
    stars INT not null check (stars >= 1 and stars <= 5),
    created_at TIMESTAMP default current_timestamp
);
select * from orders;
insert into reviews (order_id, reviewer_id, reviewee_id, stars) values
(1, 2, 1, 5),
(2, 3, 2, 4);

 -- (b) Thêm chỉ mục cho QT3 — mỗi tin đăng chỉ có tối đa một đơn chưa kết thúc:
CREATE UNIQUE INDEX one_active_order_per_post
  ON orders (post_id)
  WHERE status IN ('pending', 'confirmed');

-- Yêu cầu kiểm chứng: 
--đánh giá thứ hai cho cùng một đơn bị từ chối
insert into reviews (order_id, reviewer_id, reviewee_id, stars) values
(1, 2, 1, 2);
-- đơn pending thứ hai của cùng một tin bị từ chối
INSERT INTO orders (post_id, buyer_id, amount, status)
VALUES (2, 3, 500, 'pending');

INSERT INTO orders (post_id, buyer_id, amount, status)
VALUES (2, 4, 500, 'pending');

-- nhưng sau khi chuyển đơn cũ sang cancelled thì tạo được đơn mới.
UPDATE orders SET status = 'cancelled' WHERE post_id = 2 AND status = 'confirmed';
INSERT INTO orders (post_id, buyer_id, amount, status) VALUES (2, 4, 500, 'pending');