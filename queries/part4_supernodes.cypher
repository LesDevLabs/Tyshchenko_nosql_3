MATCH (u:User)-[r:RATED]->()
WITH u, count(r) AS degree
ORDER BY degree DESC
LIMIT 10
RETURN u.userId, degree;

MATCH ()-[r:RATED]->(m:Movie)
WITH m, count(r) AS degree
ORDER BY degree DESC
LIMIT 10
RETURN m.movieId, m.title, degree;

MATCH (m:Movie)-[:HAS_GENRE]->(g:Genre)
WITH g, count(m) AS movieCount
ORDER BY movieCount DESC
RETURN g.name, movieCount;
