
const { Pool } = require('pg');
const fs = require('node:fs');

const isPostgres = process.env.DB_TYPE === 'postgres';

let db;

if (isPostgres) {
    db = new Pool({
        host: process.env.DB_HOST,
        port: Number(process.env.DB_PORT || 5432),
        database: process.env.DB_NAME,
        user: process.env.DB_USER,
        password: process.env.DB_PASSWORD,
        ssl: {
            ca: fs.readFileSync(process.env.DB_CA_PATH, 'utf8'),
            rejectUnauthorized: true
        },
        max: 5,
        connectionTimeoutMillis: 10000
    });
} else {
    const { DatabaseSync } = require('node:sqlite');
    db = new DatabaseSync('orders.db');
}

module.exports = { db, isPostgres };
