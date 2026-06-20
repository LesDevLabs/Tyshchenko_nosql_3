import csv
import os

os.makedirs('import', exist_ok=True)

with open('data/movies.dat', encoding='latin-1') as fin, open('import/movies.csv', 'w', newline='', encoding='utf-8') as fout:
    w = csv.writer(fout)
    w.writerow(['movieId', 'title', 'genres'])
    for line in fin:
        w.writerow(line.strip().split('::'))

with open('data/ratings.dat', encoding='latin-1') as fin, open('import/ratings.csv', 'w', newline='', encoding='utf-8') as fout:
    w = csv.writer(fout)
    w.writerow(['userId', 'movieId', 'rating', 'timestamp'])
    for line in fin:
        w.writerow(line.strip().split('::'))

with open('data/users.dat', encoding='latin-1') as fin, open('import/users.csv', 'w', newline='', encoding='utf-8') as fout:
    w = csv.writer(fout)
    w.writerow(['userId', 'gender', 'age', 'occupation'])
    for line in fin:
        parts = line.strip().split('::')
        w.writerow(parts[:4])

print('Done.')
