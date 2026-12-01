# 도서 대여 데이터베이스 (SQLite)

백엔드 프레임워크 없이 SQL만으로 **데이터 모델링 → 데이터 입력 → 요구사항을 SQL로 해결**하는 흐름을 실습한 결과물입니다.

- DB: **SQLite 3** (파일 기반, 별도 서버 불필요)
- 실행 도구: `sqlite3` CLI
- 주제: 도서 대여 (회원 / 도서 / 카테고리 / 대여 기록)

## 제출물 구성

| 파일 | 내용 |
|---|---|
| [`01_schema.sql`](01_schema.sql) | 스키마 생성 (CREATE TABLE, PK/FK/제약조건) |
| [`02_data.sql`](02_data.sql) | 샘플 데이터 INSERT (테이블당 10행 이상) |
| [`03_queries.sql`](03_queries.sql) | 핵심 쿼리 17개 (각 쿼리에 한 줄 설명) |
| [`results/`](results) | 쿼리별 실행 결과 텍스트 (`Q01.txt` ~ `Q17.txt`) |
| [`run.sh`](run.sh) | DB 생성 → 데이터 입력 → 쿼리 실행 → 결과 저장 자동화 |

## 실행 방법

```bash
./run.sh            # library.db 생성 후 results/ 에 쿼리별 결과 저장
```

직접 실행하려면:

```bash
sqlite3 library.db < 01_schema.sql
sqlite3 library.db < 02_data.sql
sqlite3 -header -box library.db < 03_queries.sql
```

> SQLite는 FK 검사가 기본으로 꺼져 있어서, 각 SQL 파일 맨 위에 `PRAGMA foreign_keys = ON;` 을 넣었습니다.
> 이 설정 덕분에 존재하지 않는 회원/도서를 참조하는 대여 기록은 `FOREIGN KEY constraint failed` 로 막힙니다.

## ERD

```mermaid
erDiagram
    category ||--o{ book   : "분류한다"
    member   ||--o{ rental : "빌린다"
    book     ||--o{ rental : "대여된다"

    category {
        INTEGER category_id PK
        VARCHAR name "NOT NULL, UNIQUE"
        VARCHAR description
    }
    member {
        INTEGER member_id PK
        VARCHAR name "NOT NULL"
        VARCHAR email "NOT NULL, UNIQUE"
        VARCHAR phone
        DATE joined_at "NOT NULL"
    }
    book {
        INTEGER book_id PK
        INTEGER category_id FK
        VARCHAR title "NOT NULL"
        VARCHAR author "NOT NULL"
        VARCHAR isbn "NOT NULL, UNIQUE"
        INTEGER published_year
        INTEGER stock "NOT NULL, CHECK >= 0"
    }
    rental {
        INTEGER rental_id PK
        INTEGER member_id FK
        INTEGER book_id FK
        DATE rented_at "NOT NULL"
        DATE due_at "NOT NULL"
        DATE returned_at "NULL = 미반납"
        VARCHAR status "RENTED / RETURNED / OVERDUE"
    }
```

### 1:N 관계 (3개)

- `book.category_id → category.category_id` : 한 카테고리에 여러 도서
- `rental.member_id → member.member_id` : 한 회원이 여러 번 대여
- `rental.book_id → book.book_id` : 한 도서가 여러 번 대여됨

`rental`은 `member`와 `book` 사이의 N:M 관계를 풀어주는 연결 테이블 역할도 합니다.

### 제약조건

| 종류 | 적용 위치 |
|---|---|
| PRIMARY KEY | 모든 테이블의 `*_id` |
| FOREIGN KEY | `book.category_id`, `rental.member_id`, `rental.book_id` |
| NOT NULL | `member.name`, `member.email`, `book.title`, `rental.rented_at` 등 |
| UNIQUE | `category.name`, `member.email`, `book.isbn` |
| CHECK | `book.stock >= 0`, `rental.status IN (...)`, `rental.due_at >= rented_at` |
| DEFAULT | `book.stock = 1`, `rental.status = 'RENTED'` |

## 샘플 데이터

| 테이블 | 행 수 | 특징 |
|---|---|---|
| category | 10 | 여행·요리 카테고리는 도서 0권 (LEFT JOIN 확인용) |
| member | 12 | 11·12번 회원은 대여 기록 없음 (서브쿼리 확인용) |
| book | 15 | 14·15번 도서는 대여된 적 없음 (LEFT JOIN 확인용) |
| rental | 25 | 기준일 2026-12-01 기준 미반납 9건, 그중 연체 4건 |

결과가 실행 날짜에 따라 바뀌지 않도록 "오늘"을 `2026-12-01`로 고정했습니다.

## 쿼리 목록

| # | 분류 | 무엇을 확인하는 쿼리인지 | 결과 |
|---|---|---|---|
| Q01 | 기본 조회 | 2022년 이후 출판 도서를 최신순으로 (WHERE + ORDER BY) | [보기](results/Q01.txt) |
| Q02 | 기본 조회 | 제목에 '데이터'가 들어간 도서 검색 (LIKE) | [보기](results/Q02.txt) |
| Q03 | 기본 조회 | 최근 가입 회원 5명 (ORDER BY + LIMIT) | [보기](results/Q03.txt) |
| Q04 | 기본 조회 | 최근 30일 대여 기록 | [보기](results/Q04.txt) |
| Q05 | INNER JOIN | 현재 대여 중인 책 목록과 대여 회원 (3테이블) | [보기](results/Q05.txt) |
| Q06 | INNER JOIN | 도서별 카테고리 이름 | [보기](results/Q06.txt) |
| Q07 | INNER JOIN | 반납 예정일을 넘겨 반납한 기록 | [보기](results/Q07.txt) |
| Q08 | LEFT JOIN | 한 번도 대여되지 않은 도서 | [보기](results/Q08.txt) |
| Q09 | 집계 | 회원별 대여 횟수 (0회 포함, COUNT) | [보기](results/Q09.txt) |
| Q10 | 집계 | 카테고리별 도서 종수·총 재고 (COUNT + SUM) | [보기](results/Q10.txt) |
| Q11 | 집계·랭킹 | 인기 도서 TOP 5 | [보기](results/Q11.txt) |
| Q12 | 집계 | 카테고리별 평균 대여 기간 (AVG + HAVING) | [보기](results/Q12.txt) |
| Q13 | 서브쿼리 | 대여 기록이 없는 회원 (NOT IN) | [보기](results/Q13.txt) |
| Q14 | 서브쿼리 | 1인당 평균보다 많이 빌린 회원 | [보기](results/Q14.txt) |
| Q15 | 인덱스 | `rental.member_id` 인덱스 생성 + 실행 계획 확인 | [보기](results/Q15.txt) |
| Q16 | UPDATE | 기한 지난 미반납 대여를 OVERDUE로 변경 | [보기](results/Q16.txt) |
| Q17 | DELETE | 2026-09-01 이전 반납 완료 기록 삭제 | [보기](results/Q17.txt) |

### 인덱스 적용 이유

`rental.member_id`는 "회원별 대여 내역 조회"와 `member`–`rental` JOIN에 계속 쓰이는 컬럼입니다.
인덱스가 없으면 매번 rental 전체를 훑어야 하지만, 인덱스를 만들면 Q15 결과처럼
`SEARCH rental USING INDEX idx_rental_member_id` 로 필요한 행만 바로 찾습니다.

### SQLite 전용 문법

표준 SQL 범위로 작성했고, SQLite 전용 문법을 쓴 곳에는 주석을 달았습니다.

- `PRAGMA foreign_keys = ON` : FK 검사 켜기
- `date('2026-12-01', '-30 days')` : 날짜 연산 (Q04)
- `julianday()` : 날짜 차이 계산 (Q12)
- `EXPLAIN QUERY PLAN` : 실행 계획 확인 (Q15)
