# College Fee Manager

Online fee management web app (works on PC, phone and as an installable app).
Data is stored in Supabase; login is by email + password.

## GitHub Pages par host karna
1. github.com par login karein -> **New repository** -> naam `fee-manager` -> **Public** -> Create.
2. **Add file -> Upload files** -> is folder ki **saari files** (index.html, manifest.json, sw.js, icon-192.png, icon-512.png, .nojekyll) drag karein -> **Commit changes**.
3. **Settings -> Pages** -> Source: **Deploy from a branch** -> Branch: **main**, folder **/ (root)** -> Save.
4. 1-2 minute baad link milega: `https://<aapka-username>.github.io/fee-manager/`
5. Link Chrome/Edge me kholein -> login -> **Install app** (PC par address bar ka install icon).

## Update karna
Nayi `index.html` ko repo me dobara upload karein (same naam, Replace). `sw.js` me `fee-v11` ko `fee-v12` karein taaki purani cache hat jaye.

## Zaroori
- Supabase me tables + users + roles pehle se bane hone chahiye (SQL steps).
- Is repo me sirf code hai, student data nahi. Data Supabase me login ke peeche surakshit hai.

## Users & Activity (Admin)
Supabase SQL Editor me `SQL-users-activity.sql` ek baar chalayein. Phir Admin login -> **Users & Activity**: clerk ko lock/unlock, feature access, aur activity log.
