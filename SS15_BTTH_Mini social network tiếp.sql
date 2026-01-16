CREATE TABLE user_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    action VARCHAR(50),
    log_time DATETIME DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //

CREATE PROCEDURE sp_register_user (
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    IF EXISTS (SELECT 1 FROM Users WHERE username = p_username) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Username already exists';
    END IF;

    IF EXISTS (SELECT 1 FROM Users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email already exists';
    END IF;

    INSERT INTO Users(username, password, email)
    VALUES (p_username, p_password, p_email);
END;
//

CREATE TRIGGER trg_user_register_log
AFTER INSERT ON Users
FOR EACH ROW
BEGIN
    INSERT INTO user_log(user_id, action)
    VALUES (NEW.user_id, 'REGISTER');
END;
//
DELIMITER ;

CALL sp_register_user('alice','123','alice@gmail.com');
CALL sp_register_user('bob','123','bob@gmail.com');
CALL sp_register_user('charlie','123','charlie@gmail.com');

SELECT * FROM Users;
SELECT * FROM user_log;

CREATE TABLE post_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    post_id INT,
    action VARCHAR(50),
    log_time DATETIME DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //

CREATE PROCEDURE sp_create_post (
    IN p_user_id INT,
    IN p_content TEXT
)
BEGIN
    IF p_content IS NULL OR p_content = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Post content cannot be empty';
    END IF;

    INSERT INTO Posts(user_id, content)
    VALUES (p_user_id, p_content);
END;
//

CREATE TRIGGER trg_post_log
AFTER INSERT ON Posts
FOR EACH ROW
BEGIN
    INSERT INTO post_log(post_id, action)
    VALUES (NEW.post_id, 'CREATE_POST');
END;
//
DELIMITER ;

CALL sp_create_post(1,'Hello world');
CALL sp_create_post(2,'My first post');
CALL sp_create_post(3,'Learning MySQL');

SELECT * FROM Posts;
SELECT * FROM post_log;

ALTER TABLE Posts ADD COLUMN like_count INT DEFAULT 0;

CREATE TABLE like_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    post_id INT,
    action VARCHAR(20),
    log_time DATETIME DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //

CREATE TRIGGER trg_like_insert
AFTER INSERT ON Likes
FOR EACH ROW
BEGIN
    UPDATE Posts
    SET like_count = like_count + 1
    WHERE post_id = NEW.post_id;

    INSERT INTO like_log(user_id, post_id, action)
    VALUES (NEW.user_id, NEW.post_id, 'LIKE');
END;
//

CREATE TRIGGER trg_like_delete
AFTER DELETE ON Likes
FOR EACH ROW
BEGIN
    UPDATE Posts
    SET like_count = like_count - 1
    WHERE post_id = OLD.post_id;

    INSERT INTO like_log(user_id, post_id, action)
    VALUES (OLD.user_id, OLD.post_id, 'UNLIKE');
END;
//
DELIMITER ;

INSERT INTO Likes VALUES (1,1,NOW());
INSERT INTO Likes VALUES (2,1,NOW());
DELETE FROM Likes WHERE user_id=1 AND post_id=1;

SELECT post_id, like_count FROM Posts;
SELECT * FROM like_log;

CREATE TABLE friend_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    friend_id INT,
    action VARCHAR(50),
    log_time DATETIME DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //

CREATE PROCEDURE sp_send_friend_request (
    IN p_sender INT,
    IN p_receiver INT
)
BEGIN
    IF p_sender = p_receiver THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot send request to yourself';
    END IF;

    IF EXISTS (
        SELECT 1 FROM Friends
        WHERE user_id = p_sender AND friend_id = p_receiver
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Friend request already exists';
    END IF;

    INSERT INTO Friends(user_id, friend_id, status)
    VALUES (p_sender, p_receiver, 'pending');
END;
//

CREATE TRIGGER trg_friend_log
AFTER INSERT ON Friends
FOR EACH ROW
BEGIN
    INSERT INTO friend_log(user_id, friend_id, action)
    VALUES (NEW.user_id, NEW.friend_id, 'SEND_REQUEST');
END;
//
DELIMITER ;

CALL sp_send_friend_request(1,2);
CALL sp_send_friend_request(2,3);

SELECT * FROM Friends;
SELECT * FROM friend_log;

DELIMITER //

CREATE TRIGGER trg_accept_friend
AFTER UPDATE ON Friends
FOR EACH ROW
BEGIN
    IF OLD.status = 'pending' AND NEW.status = 'accepted' THEN
        INSERT IGNORE INTO Friends(user_id, friend_id, status)
        VALUES (NEW.friend_id, NEW.user_id, 'accepted');
    END IF;
END;
//
DELIMITER ;

UPDATE Friends SET status='accepted'
WHERE user_id=1 AND friend_id=2;

SELECT * FROM Friends;

DELIMITER //

CREATE PROCEDURE sp_remove_friend (
    IN p_user INT,
    IN p_friend INT
)
BEGIN
    START TRANSACTION;

    DELETE FROM Friends WHERE user_id=p_user AND friend_id=p_friend;
    DELETE FROM Friends WHERE user_id=p_friend AND friend_id=p_user;

    COMMIT;
END;
//
DELIMITER ;

CALL sp_remove_friend(1,2);
SELECT * FROM Friends;

DELIMITER //

CREATE PROCEDURE sp_delete_post (
    IN p_post_id INT,
    IN p_user_id INT
)
BEGIN
    START TRANSACTION;

    IF NOT EXISTS (
        SELECT 1 FROM Posts
        WHERE post_id=p_post_id AND user_id=p_user_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='No permission to delete post';
    END IF;

    DELETE FROM Posts WHERE post_id=p_post_id;

    COMMIT;
END;
//
DELIMITER ;

CALL sp_delete_post(1,1);
SELECT * FROM Posts;
SELECT * FROM Likes;
SELECT * FROM Comments;

DELIMITER //

CREATE PROCEDURE sp_delete_user (
    IN p_user_id INT
)
BEGIN
    START TRANSACTION;

    DELETE FROM Users WHERE user_id=p_user_id;

    COMMIT;
END;
//
DELIMITER ;

CALL sp_delete_user(3);

SELECT * FROM Users;
SELECT * FROM Posts;
SELECT * FROM Comments;
SELECT * FROM Likes;
SELECT * FROM Friends;

