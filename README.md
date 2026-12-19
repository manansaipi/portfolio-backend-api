# Portfolio Backend API

The backend service for Abdul Mannan Saipi's personal portfolio website, built with FastAPI. It handles data for projects, experiences, blog posts, terminal logs, and integrates with the Google Gemini API to power an interactive AI terminal assistant.

## Features

- **Domain-Driven Architecture**: Structured into feature-based modules inside `app/modules/` (e.g., `projects`, `terminal`, `auth`), encapsulating endpoints, database models, and validation schemas together for high cohesion and scalability.
- **RESTful Endpoints**: CRUD operations for Projects, Experiences, Writings, Comments, and Certificates.
- **Interactive AI & TTS**: Uses Google Gemini to act as a personal assistant representing Abdul Mannan Saipi, answering questions based on provided context. Also utilizes ElevenLabs for realistic Text-to-Speech generation.
- **Terminal Logs**: Tracks, filters, and paginates terminal interactions (including AI mode vs. Standard mode) and logs user metadata (IP, Country, Execution Time) for analytics.
- **Security & Rate Limiting**: Employs JWT-based authentication for admin routes and SlowAPI for rate limiting to prevent abuse.
- **Relational Database**: Uses SQLAlchemy ORM to manage interactions with the database (MySQL 8 in production on the VPS; any SQLAlchemy URL locally).

## Technologies Used

- **Framework:** FastAPI
- **Database ORM:** SQLAlchemy
- **Authentication:** JWT (JSON Web Tokens), Passlib (Bcrypt)
- **AI Integration:** Google GenAI SDK (Gemini Models), ElevenLabs (TTS)
- **Database Migrations:** Alembic
- **Rate Limiting:** SlowAPI
- **Testing:** Pytest, HTTPX

## Installation

### Prerequisites

- Python 3.10+
- pip

### Setup

1. **Clone the repository:**
   ```bash
   git clone https://github.com/manansaipi/portfolio-backend-api.git
   cd portfolio-backend-api
   ```

2. **Create a virtual environment:**
   ```bash
   python -m venv venv
   source venv/bin/activate  # On Windows use `venv\Scripts\activate`
   ```

3. **Install dependencies:**
   ```bash
   pip install -r requirements.txt
   ```

4. **Environment Variables:**
   Create a `.env` file in the root directory and add the following keys:
   ```env
   # Database
   DATABASE_URL=mysql+pymysql://portfolio_user:portfoliopassword@127.0.0.1:3310/portfolio_db?charset=utf8mb4  # local MySQL, see "Local database"

   # Security
   SECRET_KEY=your_super_secret_jwt_key
   ADMIN_USERNAME=admin
   ADMIN_PASSWORD_HASH=$2b$12$YourHashedPasswordHere

   # AI Integration
   GEMINI_API_KEY=your_gemini_api_key_here
   GEMINI_API_KEY_2=optional_backup_gemini_api_key_here
   
   # Text to Speech Integration
   ELEVENLABS_API_KEY=your_elevenlabs_api_key_here
   ELEVENLABS_API_KEY_2=optional_backup_elevenlabs_key
   ELEVENLABS_API_KEY_3=optional_backup_elevenlabs_key
   ```
   Keep production values out of the active lines. If you want them for reference, add them at the bottom as a
   commented block headed `PRODUCTION` (the live copy is `/opt/portfolio/.env` on the VPS).

5. **Local database:**
   `docker-compose.yml` runs a MySQL 8 matching production on `127.0.0.1:3310` (3306 is left for a system MySQL/MariaDB,
   3307 for the production SSH tunnel):
   ```bash
   docker compose up -d db
   ```
   Load (or refresh) it with a copy of the production data:
   ```bash
   ssh automatiese-admin 'docker exec automatiese-mysql sh -c "mysqldump -uroot -p\"\$MYSQL_ROOT_PASSWORD\" --single-transaction --set-gtid-purged=OFF --no-tablespaces portfolio_db"' \
     | docker exec -i portfolio_mysql mysql -uportfolio_user -pportfoliopassword portfolio_db
   ```
   This overwrites the local tables. Production is never written to.

## Running the Application

Start the FastAPI development server:
```bash
fastapi run app/main.py
```
*Or using Uvicorn directly:*
```bash
uvicorn app.main:app --reload
```

The API will be accessible at `http://localhost:8000`. 
Interactive API documentation (Swagger UI) is automatically available at `http://localhost:8000/docs`.

## Production Deployment

Production runs as a small Docker container on the VPS, next to Automatiese, at **https://api.manansaipi.com**.
Its database is `portfolio_db` on the VPS's MySQL 8 (moved off Aiven in December 2026).

**Every push to `main` deploys automatically** (`.github/workflows/deploy.yml`: build → smoke test → GHCR → VPS → live check).
To redeploy by hand: `./deploy/deploy.sh`.

Everything else is in [`deploy/README.md`](deploy/README.md): server layout, resource limits, env vars, logs, database access, backups and restore.

## Project Structure

```
backend/
├── alembic/              # Database migration scripts
├── app/
│   ├── core/             # Infrastructure logic (auth, database, rate limiter, etc.)
│   ├── modules/          # Feature-based domain modules
│   │   ├── projects/     # (Each module contains its own router, schemas, and models)
│   │   ├── terminal/     # Terminal logs, AI responses, and TTS routing
│   │   └── ...           # (auth, comments, experiences, guestbook, etc.)
│   └── main.py           # FastAPI application factory and entry point
├── tests/                # Pytest unit tests (test_api.py, etc.)
├── deploy/               # VPS deployment (compose file, nginx block, deploy.sh, docs)
├── Dockerfile            # Production image
├── alembic.ini           # Alembic configuration
├── requirements.txt      # Python dependencies
└── .env                  # Environment variables (not tracked in Git)
```

## Running Tests

To run the automated test suite and verify all endpoints:
```bash
pytest tests/
```

## License

Distributed under the MIT License. See `LICENSE` for more information.

## Contact

Abdul Mannan Saipi - [AbdulMannan.Saipi@gmail.com](mailto:AbdulMannan.Saipi@gmail.com)

GitHub Link: [https://github.com/manansaipi](https://github.com/manansaipi)
