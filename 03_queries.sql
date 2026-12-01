-- =====================================================================
-- 03_queries.sql : 핵심 쿼리 17개
-- DB : SQLite 3
-- 기준일(오늘)은 결과 재현을 위해 '2026-12-01' 로 고정한다.
-- 수정/삭제 쿼리(Q16, Q17)는 데이터를 바꾸므로 맨 뒤에 둔다.
--
--   기본 조회  : Q01 ~ Q04
--   조인       : Q05 ~ Q08  (INNER 3개, LEFT 1개)
--   집계       : Q09 ~ Q12
--   서브쿼리   : Q13 ~ Q14
--   인덱스     : Q15
--   수정/삭제  : Q16 (UPDATE), Q17 (DELETE)
-- =====================================================================

PRAGMA foreign_keys = ON;  -- [SQLite 전용]


-- =====================================================================
-- 1. 기본 조회
-- =====================================================================

-- [Q01] 2022년 이후 출판된 도서를 최신 출판 순으로 조회 (WHERE + ORDER BY)
SELECT book_id, title, author, published_year
FROM book
WHERE published_year >= 2022
ORDER BY published_year DESC, title;

-- [Q02] 제목에 '데이터'가 들어간 도서 검색 (WHERE LIKE)
SELECT book_id, title, author
FROM book
WHERE title LIKE '%데이터%'
ORDER BY title;

-- [Q03] 가장 최근에 가입한 회원 5명 (ORDER BY + LIMIT)
SELECT member_id, name, email, joined_at
FROM member
ORDER BY joined_at DESC
LIMIT 5;

-- [Q04] 최근 30일(2026-11-01 ~ 2026-12-01) 대여 기록 (WHERE 범위 + ORDER BY)
-- [SQLite 전용] date(기준일, '-30 days') 날짜 연산 함수
SELECT rental_id, member_id, book_id, rented_at, due_at, returned_at
FROM rental
WHERE rented_at >= date('2026-12-01', '-30 days')
ORDER BY rented_at DESC;


-- =====================================================================
-- 2. 조인
-- =====================================================================

-- [Q05] 현재 대여 중인(미반납) 책 목록과 대여한 회원 (INNER JOIN 3테이블)
SELECT r.rental_id, m.name AS member_name, b.title, r.rented_at, r.due_at
FROM rental r
INNER JOIN member m ON r.member_id = m.member_id
INNER JOIN book   b ON r.book_id   = b.book_id
WHERE r.returned_at IS NULL
ORDER BY r.due_at;

-- [Q06] 도서마다 소속 카테고리 이름 함께 보기 (INNER JOIN)
SELECT b.book_id, b.title, c.name AS category_name
FROM book b
INNER JOIN category c ON b.category_id = c.category_id
ORDER BY c.category_id, b.book_id;

-- [Q07] 반납 예정일을 넘겨서 반납한(지연 반납) 기록 (INNER JOIN 3테이블)
SELECT r.rental_id, m.name AS member_name, b.title, r.due_at, r.returned_at
FROM rental r
INNER JOIN member m ON r.member_id = m.member_id
INNER JOIN book   b ON r.book_id   = b.book_id
WHERE r.returned_at > r.due_at;

-- [Q08] 한 번도 대여되지 않은 도서 찾기 (LEFT JOIN + IS NULL)
SELECT b.book_id, b.title, b.author
FROM book b
LEFT JOIN rental r ON b.book_id = r.book_id
WHERE r.rental_id IS NULL;


-- =====================================================================
-- 3. 집계
-- =====================================================================

-- [Q09] 회원별 대여 횟수 (대여 0회 회원 포함, LEFT JOIN + COUNT + GROUP BY)
SELECT m.member_id, m.name, COUNT(r.rental_id) AS rental_count
FROM member m
LEFT JOIN rental r ON m.member_id = r.member_id
GROUP BY m.member_id, m.name
ORDER BY rental_count DESC, m.member_id;

-- [Q10] 카테고리별 보유 도서 종수와 총 재고 권수 (COUNT + SUM + GROUP BY)
SELECT c.name AS category_name,
       COUNT(b.book_id)        AS book_count,
       COALESCE(SUM(b.stock), 0) AS total_stock
FROM category c
LEFT JOIN book b ON c.category_id = b.category_id
GROUP BY c.category_id, c.name
ORDER BY total_stock DESC, c.category_id;

-- [Q11] 가장 많이 대여된 인기 도서 TOP 5 (COUNT + GROUP BY + 랭킹)
SELECT b.title, COUNT(*) AS rental_count
FROM rental r
INNER JOIN book b ON r.book_id = b.book_id
GROUP BY b.book_id, b.title
ORDER BY rental_count DESC, b.book_id
LIMIT 5;

-- [Q12] 반납 완료 기준, 카테고리별 평균 대여 기간(일) (AVG + GROUP BY + HAVING)
-- [SQLite 전용] julianday() : 날짜를 일 단위 숫자로 바꿔 날짜 차이를 계산
SELECT c.name AS category_name,
       COUNT(*) AS returned_count,
       ROUND(AVG(julianday(r.returned_at) - julianday(r.rented_at)), 1) AS avg_days
FROM rental r
INNER JOIN book     b ON r.book_id     = b.book_id
INNER JOIN category c ON b.category_id = c.category_id
WHERE r.returned_at IS NOT NULL
GROUP BY c.category_id, c.name
HAVING COUNT(*) >= 2
ORDER BY avg_days DESC;


-- =====================================================================
-- 4. 서브쿼리
-- =====================================================================

-- [Q13] 대여 기록이 한 번도 없는 회원 찾기 (NOT IN 서브쿼리)
SELECT member_id, name, joined_at
FROM member
WHERE member_id NOT IN (SELECT member_id FROM rental);

-- [Q14] 회원 1인당 평균 대여 횟수보다 많이 빌린 회원 (HAVING 안의 서브쿼리)
SELECT m.name, COUNT(*) AS rental_count
FROM rental r
INNER JOIN member m ON r.member_id = m.member_id
GROUP BY m.member_id, m.name
HAVING COUNT(*) > (
    SELECT CAST(COUNT(*) AS REAL) / (SELECT COUNT(*) FROM member)
    FROM rental
)
ORDER BY rental_count DESC;


-- =====================================================================
-- 5. 인덱스
-- =====================================================================

-- [Q15] rental.member_id 에 인덱스 생성 후 실행 계획 확인
-- 적용 이유: 회원별 대여 조회·JOIN 이 rental.member_id 로 자주 일어나는데,
--           인덱스가 없으면 매번 rental 전체를 훑어야(Full Scan) 하기 때문.
CREATE INDEX idx_rental_member_id ON rental (member_id);
-- [SQLite 전용] EXPLAIN QUERY PLAN : 쿼리가 인덱스를 타는지 확인
EXPLAIN QUERY PLAN
SELECT * FROM rental WHERE member_id = 1;


-- =====================================================================
-- 6. 데이터 수정 및 삭제
-- =====================================================================

-- [Q16] 반납 예정일(due_at)이 지났는데 미반납인 대여를 연체(OVERDUE) 상태로 변경 (UPDATE)
UPDATE rental
SET status = 'OVERDUE'
WHERE returned_at IS NULL
  AND due_at < '2026-12-01';
-- 변경 결과 확인
SELECT rental_id, member_id, book_id, due_at, returned_at, status
FROM rental
WHERE status = 'OVERDUE';

-- [Q17] 2026-09-01 이전에 반납 완료된 오래된 대여 기록 삭제 (DELETE)
DELETE FROM rental
WHERE status = 'RETURNED'
  AND returned_at < '2026-09-01';
-- 삭제 결과 확인 (남은 행 수와 가장 오래된 기록)
SELECT COUNT(*) AS remaining_rows, MIN(rented_at) AS oldest_rented_at
FROM rental;
