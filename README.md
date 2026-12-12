# SIPINA

SIPINA (*Sistem Informasi Peminjaman Kendaraan dan Ruangan*) is a web application for booking official vehicles and meeting rooms and for reporting facility problems. The team listed [below](#team) developed it for the East Java Provincial Public Works and Highways Agency (*Dinas Pekerjaan Umum Bina Marga Provinsi Jawa Timur*), Indonesia.

- **Frontend:** React 19, TypeScript, Vite, Tailwind CSS 3
- **Backend:** PHP 8.2+, PDO, PHPWord
- **Database:** MySQL/MariaDB or PostgreSQL
- **Interface language:** Indonesian

![SIPINA homepage](docs/images/homepage.png)

## Features

| Role | Capabilities |
| --- | --- |
| Employee | Browse cars, motorcycles, and rooms. Submit, cancel, and return bookings. File complaints. Update contact details, password, and avatar. |
| Admin | Approve or reject bookings, with a required reason for rejection. Manage assets and employee accounts. Review complaints and export them as Word documents or print them to PDF. View a summary of asset status and recent bookings. |
| Super admin | All admin capabilities, plus granting and revoking admin access. |

## Booking workflow

```mermaid
stateDiagram-v2
    state "Pending (Diproses)" as pending
    state "Approved (Disetujui)" as approved
    state "Rejected (Ditolak)" as rejected
    state "Returned (Dikembalikan)" as returned
    state "Cancelled (Dibatalkan)" as cancelled
    [*] --> pending
    pending --> approved
    pending --> rejected
    pending --> cancelled
    approved --> returned
    approved --> cancelled
```

When an employee submits a booking, the API opens a transaction, locks the asset row with `SELECT ... FOR UPDATE`, and checks for overlapping dates before it saves the request. It checks again when an admin approves the booking. Conflicting requests receive HTTP 409.

## Architecture

```mermaid
flowchart LR
    browser([Browser]) --> react["React frontend"]
    react -->|"JSON, session cookie, CSRF token"| api["PHP API"]
    api -->|PDO| db[("MySQL/MariaDB<br/>or PostgreSQL")]
    api -->|PHPWord| docx["Complaint report (.docx)"]
```

### Security measures

- The API stores passwords as bcrypt hashes and uses prepared statements for user input.
- Requests that change data require a CSRF token.
- The API checks roles on the server and limits employees to their own bookings and complaints.
- Session cookies are HTTP-only, and sessions expire after two hours of inactivity.
- The login endpoint blocks an IP address after eight failed attempts within 15 minutes.

## Running locally

Requirements: PHP 8.2 or later with the PDO, GD, and Zip extensions, Composer, Apache, MySQL/MariaDB or PostgreSQL, and Node.js 22.12+ or 24.

The Vite development server forwards API requests to `http://localhost/ProjectBinaMarga`, so clone the repository into a folder with that name inside your web root (`htdocs` in XAMPP).

1. Clone the repository and install the PHP dependencies.

   ```bash
   git clone https://github.com/NANDAGPP/peminjaman-bina-marga.git ProjectBinaMarga
   cd ProjectBinaMarga
   composer install
   cp .env.example .env
   ```

2. Create a database named `sipina`. Import `sipina.sql` for MySQL/MariaDB or `binamarga_postgresql.sql` for PostgreSQL.

3. Set the connection values in `.env`. The template uses PostgreSQL. For MySQL/MariaDB, set `DB_DRIVER=mysql` and `DB_PORT=3306`.

4. Start Apache and the database, then run the frontend.

   ```bash
   cd frontend
   npm install
   npm run dev    # http://localhost:5173
   ```

The SQL files create a super admin account for local use (`admin` / `admin123`).

Before deploying, change that password. On Apache, the included `.htaccess` denies web access to `.env`, `.sql`, and other server-side files, provided that `AllowOverride` permits it. Other web servers need equivalent rules.

### Tests

```bash
cd frontend
npm test
```

The suite contains 116 frontend tests in 19 files, written with Vitest and React Testing Library.

## Repository structure

| Path | Contents |
| --- | --- |
| `api/` | PHP endpoints for authentication, bookings, complaints, users, and the dashboard |
| `auth_guard.php`, `session_db.php`, `koneksi.php` | Session and CSRF handling, database sessions, and the database connection |
| `frontend/src/` | React components, API client, and tests |
| `assets/`, `index.html` | Production build of the frontend |
| `migrasi/` | SQL migration that adds integrity constraints to an existing database |
| `tests/integritas/` | Shell script for testing API data integrity |
| `sipina.sql`, `binamarga_postgresql.sql` | Database schemas and initial data |

Table names, status values, and code comments are in Indonesian. Common terms: *peminjaman* (booking), *pengaduan* (complaint), *kendaraan* (vehicle), *ruangan* (room), *pegawai* (employee).

## Limitations

- Conflict checks use whole days. The application records a start time but does not support several bookings of one asset on the same day.
- Automated tests cover the frontend only. The API integrity script in `tests/integritas/` has not been run yet.
- The application does not send email or push notifications. Employees check booking status in their profile.

## Team

Andyna Aulia Azzahra, Desy Sukma Melati, Rakadia Pangestu, Muhammad Ryan Ardi Ansyah, Nanda Gustisyah Putra Pratama, and Erik Rahman, S.Kom., M.M.S.I.

### My role

I am [Nanda Gustisyah Putra Pratama](https://github.com/NANDAGPP), the full-stack developer on this project and the maintainer of this repository. I worked on:

- **Frontend:** the React interface for employees and admins
- **Backend:** the PHP API for authentication, bookings, complaints, and user management
- **Database:** schema design and management for MySQL/MariaDB and PostgreSQL

## Copyright

© 2026 LPPM UNESA. All rights reserved.

The work is recorded with Indonesia's Directorate General of Intellectual Property (DJKI) as a computer program.

| Item | Detail |
| --- | --- |
| Title | *Sistem Informasi Peminjaman Kendaraan dan Ruangan (SIPINA)* |
| Copyright holder | LPPM UNESA (research and community service institute, Universitas Negeri Surabaya) |
| Record number | 001557643 |
| Application | EC002026205411, 21 October 2026 |

The source code is public for viewing and is not open source. Copying, modifying, or distributing it requires written permission from the copyright holder. See [LICENSE](LICENSE) (in Indonesian).
