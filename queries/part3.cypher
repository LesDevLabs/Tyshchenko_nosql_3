MATCH (m:Movie)-[:HAS_GENRE]->(g:Genre {name: 'Thriller'})
MATCH (u:User)-[r:RATED]->(m)
WITH m, avg(r.rating) AS avgRating, count(r) AS cnt
WHERE avgRating > 4.0 AND cnt >= 10
RETURN m.title AS title, round(avgRating, 2) AS avgRating, cnt AS votes
ORDER BY avgRating DESC;

MATCH (u:User)-[r:RATED]->(m:Movie)
WHERE r.rating = 5
WITH u, count(m) AS fiveStarCount
WHERE fiveStarCount > 50
RETURN u.userId, fiveStarCount
ORDER BY fiveStarCount DESC;

MATCH (u1:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User {userId: 2})
WHERE r1.rating >= 4 AND r2.rating >= 4
RETURN m.title, r1.rating AS user1Rating, r2.rating AS user2Rating
ORDER BY r1.rating + r2.rating DESC;

MATCH (m:Movie)-[:HAS_GENRE]->(g:Genre)
MATCH (u:User)-[r:RATED]->(m)
WITH g.name AS genre, avg(r.rating) AS avgRating, count(r) AS totalRatings
WHERE totalRatings >= 100
RETURN genre, round(avgRating, 2) AS avgRating, totalRatings
ORDER BY avgRating DESC;

MATCH (me:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(similar:User)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND similar <> me
WITH me, similar, count(m) AS commonMovies
ORDER BY commonMovies DESC
LIMIT 10
MATCH (similar)-[r3:RATED]->(rec:Movie)
WHERE r3.rating >= 4 AND NOT (me)-[:RATED]->(rec)
RETURN rec.title AS recommended, count(similar) AS recommendedBy, round(avg(r3.rating), 2) AS avgRating
ORDER BY recommendedBy DESC, avgRating DESC
LIMIT 20;

MATCH path = shortestPath(
  (u1:User {userId: 1})-[:RATED*..10]-(u2:User {userId: 100})
)
RETURN length(path) AS pathLength, [n IN nodes(path) | coalesce(n.title, toString(n.userId))] AS chain;
