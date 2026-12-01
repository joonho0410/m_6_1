-- =====================================================================
-- 01_schema.sql : 도서 대여 서비스 스키마
-- DB : SQLite 3
-- 실행 순서 : 부모 테이블(category, member) → book → rental
-- =====================================================================

-- [SQLite 전용] SQLite는 FK 검사가 기본 OFF 이므로 연결마다 켜야 한다.
PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS rental;
DROP TABLE IF EXISTS book;
DROP TABLE IF EXISTS member;
DROP TABLE IF EXISTS category;

-- 도서 분류
CREATE TABLE category (
    category_id   INTEGER      PRIMARY KEY,
    name          VARCHAR(50)  NOT NULL UNIQUE,
    description   VARCHAR(200)
);

-- 회원
CREATE TABLE member (
    member_id     INTEGER      PRIMARY KEY,
    name          VARCHAR(50)  NOT NULL,
    email         VARCHAR(100) NOT NULL UNIQUE,
    phone         VARCHAR(20),
    joined_at     DATE         NOT NULL
);

-- 도서 (category 1 : N book)
CREATE TABLE book (
    book_id         INTEGER      PRIMARY KEY,
    category_id     INTEGER      NOT NULL,
    title           VARCHAR(200) NOT NULL,
    author          VARCHAR(100) NOT NULL,
    isbn            VARCHAR(20)  NOT NULL UNIQUE,
    published_year  INTEGER,
    stock           INTEGER      NOT NULL DEFAULT 1 CHECK (stock >= 0),
    FOREIGN KEY (category_id) REFERENCES category (category_id)
);

-- 대여 기록 (member 1 : N rental, book 1 : N rental)
CREATE TABLE rental (
    rental_id     INTEGER      PRIMARY KEY,
    member_id     INTEGER      NOT NULL,
    book_id       INTEGER      NOT NULL,
    rented_at     DATE         NOT NULL,
    due_at        DATE         NOT NULL,
    returned_at   DATE,                       -- NULL 이면 아직 반납 전
    status        VARCHAR(10)  NOT NULL DEFAULT 'RENTED'
                  CHECK (status IN ('RENTED', 'RETURNED', 'OVERDUE')),
    CHECK (due_at >= rented_at),
    FOREIGN KEY (member_id) REFERENCES member (member_id),
    FOREIGN KEY (book_id)   REFERENCES book (book_id)
);
