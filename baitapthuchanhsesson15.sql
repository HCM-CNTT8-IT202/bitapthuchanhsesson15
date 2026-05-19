CREATE DATABASE social_network_db;
USE social_network_db;

CREATE TABLE users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    post_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    like_count INT DEFAULT 0,
    comment_count INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id)
);

CREATE TABLE comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    FOREIGN KEY (post_id)
        REFERENCES posts(post_id)
);

CREATE TABLE likes (
    like_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    FOREIGN KEY (post_id)
        REFERENCES posts(post_id),

    UNIQUE(user_id, post_id)
);

CREATE TABLE friends (
    friend_relation_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    friend_id INT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id)
        REFERENCES users(user_id),

    FOREIGN KEY (friend_id)
        REFERENCES users(user_id)
);

CREATE TABLE post_logs (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    post_id INT,
    post_content TEXT,
    deleted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE posts
ADD FULLTEXT(content);

INSERT INTO users(username, password, email)
VALUES
('alice', '123456', 'alice@gmail.com'),
('bob', '123456', 'bob@gmail.com'),
('charlie', '123456', 'charlie@gmail.com');

INSERT INTO posts(user_id, content)
VALUES
(1, 'Hello everyone'),
(2, 'Learning MySQL Trigger'),
(3, 'Today is a beautiful day');

INSERT INTO comments(user_id, post_id, content)
VALUES
(2, 1, 'Nice post'),
(3, 1, 'Great'),
(1, 2, 'Good luck');

INSERT INTO likes(user_id, post_id)
VALUES
(1, 2),
(2, 1),
(3, 1);

INSERT INTO friends(user_id, friend_id)
VALUES
(1, 2),
(1, 3);

CREATE VIEW view_user_info AS
SELECT
    user_id,
    username,
    email,
    created_at
FROM users;

DELIMITER //
CREATE PROCEDURE sp_add_user(
	IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN P_email VARCHAR(100)
)
	BEGIN 
		DECLARE v_COUNT INT;
        SELECT COUNT(*)
        INTO v_count
        FROM users
        WHERE username = p_username;
        IF v_count > 0 THEN 
			SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'User already exists';
		END IF;
        SELECT COUNT(*)
        INTO v_count
        FROM users
        WHERE email = p_email;
        IF v_count > 0 THEN
			SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Email already exists';
		END IF;
        INSERT INTO users(username, password, email)
        VALUES(p_username, p_password, p_email);
	END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_after_like_insert
AFTER INSERT ON likes
FOR EACH ROW
	BEGIN
		UPDATE posts
        SET like_count = like_count + 1
        WHERE post_id = NEW.post_id;
	END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_after_like_delete
AFTER DELETE ON likes
FOR EACH ROW
	BEGIN 
		UPDATE posts
        SET like_count =
			CASE 
				WHEN like_count > 0 THEN like_count -1
                ELSE 0
			END
		WHERE post_id = OLD.post_id;
	END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_after_comment_insert
AFTER INSERT ON comments
FOR EACH ROW
	BEGIN
		UPDATE posts
        SET comment_count = comment_count + 1
        WHERE post_id = NEW.post_id;
	END//
DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_after_comment_delete
AFTER DELETE ON comments
FOR EACH ROW
	BEGIN
		UPDATE posts
        SET comment_count =
			CASE
				WHEN comment_count > 0 THEN comment_count - 1
                ELSE 0
			END
		WHERE post_id = OLD.post_id;
	END //
DELIMITER ;

DELIMITER //
CREATE PROCEDURE sp_user_activity_report()
	BEGIN
		SELECT u.user_id, u.username,
			COUNT(DISTINCT p.post_id) AS total_posts,
            COUNT(DISTINCT l.like_id) AS total_likes,
            COUNT(DISTINCT c.comment_id) AS total_comments
		FROM users u
        LEFT JOIN posts p
			ON u.user_id = p.user_id
		LEFT JOIN likes l
			ON u.user_id = l.user_id
		LEFT JOIN comments c
			ON u.user_id = c.user_id
		GROUP BY u.user_id, u.username
        ORDER BY u.user_id;
	END //
DELIMITER ;