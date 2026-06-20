
// Крок 1: матеріалізуємо ребра фільм-фільм через спільних користувачів
MATCH (m1:Movie)<-[r1:RATED]-(u:User)-[r2:RATED]->(m2:Movie)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(m1) < id(m2)
WITH m1, m2, count(u) AS weight
WHERE size([(m1)<-[:RATED]-() | 1]) > 20
  AND size([(m2)<-[:RATED]-() | 1]) > 20
WITH m1, m2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (m1)-[co:CO_RATED]-(m2)
SET co.weight = weight;

// Крок 2: створюємо проєкцію на основі матеріалізованих ребер
CALL gds.graph.project(
  'movieGraph',
  'Movie',
  { CO_RATED: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;

// Крок 3: запускаємо PageRank
CALL gds.pageRank.stream('movieGraph', { relationshipWeightProperty: 'weight' })
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS movie, score
RETURN movie.title AS title, round(score, 4) AS pageRank
ORDER BY pageRank DESC
LIMIT 10;

// Крок 4: видаляємо проєкцію та тимчасові ребра
CALL gds.graph.drop('movieGraph');
MATCH ()-[co:CO_RATED]-()
DELETE co;


// 5.2. Виявлення спільнот (Louvain)
// не проходить по памяті Docker 5000 - тому вистачить 2000 і docker з конспекту всраний.
// 20000 зв'язків працювало 5 хвилин + скільки часу на виправлення проблем з памяю.

// Крок 1: матеріалізуємо ребра користувач-користувач через спільні фільми
MATCH (u1:User)-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(u1) < id(u2)
WITH u1, u2, count(m) AS weight
WITH u1, u2, weight
ORDER BY weight DESC
LIMIT 10000
MERGE (u1)-[sim:SIMILAR]-(u2)
SET sim.weight = weight;

// Крок 2: створюємо проєкцію
CALL gds.graph.project(
  'userSimilarity',
  'User',
  { SIMILAR: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;

// Крок 3: запускаємо Louvain — розміри кластерів
CALL gds.louvain.stream('userSimilarity')
YIELD nodeId, communityId
RETURN communityId, count(*) AS members
ORDER BY members DESC
LIMIT 10;

// Крок 4: топ-3 жанри для кожної спільноти
CALL gds.louvain.stream('userSimilarity')
YIELD nodeId, communityId
WITH gds.util.asNode(nodeId) AS user, communityId
MATCH (user)-[r:RATED]->(m:Movie)-[:HAS_GENRE]->(g:Genre)
WHERE r.rating >= 4
WITH communityId, g.name AS genre, count(*) AS cnt
ORDER BY communityId, cnt DESC
WITH communityId, collect({genre: genre, cnt: cnt})[..3] AS topGenres
RETURN communityId, topGenres
ORDER BY communityId
LIMIT 10;

// Крок 5: видаляємо проєкцію та тимчасові ребра
CALL gds.graph.drop('userSimilarity');
MATCH ()-[sim:SIMILAR]-()
DELETE sim;


// 5.3. Найкоротший шлях між користувачами

MATCH (u1:User)-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(u1) < id(u2)
WITH u1, u2, count(m) AS weight
WITH u1, u2, weight
ORDER BY weight DESC
LIMIT 20000 
MERGE (u1)-[sim:SIMILAR]-(u2)
SET sim.weight = weight;

CALL gds.graph.project(
  'userGraph',
  'User',
  { SIMILAR: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;

MATCH (source:User {userId: 1}), (target:User {userId: 100})
CALL gds.shortestPath.dijkstra.stream('userGraph', {
  sourceNode: source,
  targetNode: target,
  relationshipWeightProperty: 'weight'
})
YIELD nodeIds, totalCost
RETURN
  [id IN nodeIds | gds.util.asNode(id).userId] AS path,
  size(nodeIds) - 2 AS intermediateUsers,
  round(totalCost, 4) AS totalCost;

MATCH (source:User {userId: 1}), (target:User {userId: 500})
CALL gds.shortestPath.dijkstra.stream('userGraph', {
  sourceNode: source,
  targetNode: target,
  relationshipWeightProperty: 'weight'
})
YIELD nodeIds
RETURN [id IN nodeIds | gds.util.asNode(id).userId] AS path, size(nodeIds) - 2 AS hops;

MATCH (source:User {userId: 42}), (target:User {userId: 3000})
CALL gds.shortestPath.dijkstra.stream('userGraph', {
  sourceNode: source,
  targetNode: target,
  relationshipWeightProperty: 'weight'
})
YIELD nodeIds
RETURN [id IN nodeIds | gds.util.asNode(id).userId] AS path, size(nodeIds) - 2 AS hops;

CALL gds.graph.drop('userGraph');
