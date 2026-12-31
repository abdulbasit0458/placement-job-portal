# Placement Job Portal
Job & Application Tracker built with Laravel 13, Vue 3, Inertia, Tailwind and MySQL.

## Requirements
PHP 8.5, Composer, Node.js, MySQL 26.10

## Setup (Windows PowerShell)
1. Create a MySQL database named `placement_job_portal`.
2. Run:
```
git clone https://github.com/abdulbasit0458/placement-job-portal.git
cd placement-job-portal
composer install
copy .env.example .env
php artisan key:generate
```
3. Set your MySQL password in `.env`.
4. Run:
```
php artisan migrate --seed
npm install
npm run build
php artisan serve
```
5. Open http://127.0.0.1:8000