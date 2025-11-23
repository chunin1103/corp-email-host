const express = require('express');
const router = express.Router();
const jwt = require('jsonwebtoken');
const bcrypt = require('bcrypt');
const Joi = require('joi');
const db = require('../utils/db');
const logger = require('../utils/logger');

const JWT_SECRET = process.env.JWT_SECRET || process.env.API_SECRET;
const JWT_EXPIRATION = process.env.JWT_EXPIRATION || '24h';

// Validation schema
const loginSchema = Joi.object({
  email: Joi.string().email().required(),
  password: Joi.string().required()
});

/**
 * POST /api/v1/auth/login
 * Authenticate user and return JWT token
 */
router.post('/login', async (req, res, next) => {
  try {
    // Validate request
    const { error, value } = loginSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation Error',
        message: error.details[0].message
      });
    }

    const { email, password } = value;

    // Query user from database
    const result = await db.query(
      'SELECT email, password FROM "user" WHERE email = $1',
      [email]
    );

    if (result.rows.length === 0) {
      return res.status(401).json({
        error: 'Unauthorized',
        message: 'Invalid email or password'
      });
    }

    const user = result.rows[0];

    // Verify password (Mailu uses bcrypt)
    const passwordMatch = await bcrypt.compare(password, user.password);

    if (!passwordMatch) {
      logger.warn('Failed login attempt', { email });
      return res.status(401).json({
        error: 'Unauthorized',
        message: 'Invalid email or password'
      });
    }

    // Generate JWT token
    const token = jwt.sign(
      {
        sub: user.email,
        email: user.email,
        type: 'api_access'
      },
      JWT_SECRET,
      { expiresIn: JWT_EXPIRATION }
    );

    logger.info('User logged in successfully', { email });

    res.json({
      token,
      type: 'Bearer',
      expiresIn: JWT_EXPIRATION,
      user: {
        email: user.email
      }
    });

  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/v1/auth/token
 * Generate API token for service accounts
 */
router.post('/token', async (req, res) => {
  const apiSecret = req.headers['x-api-secret'];

  if (apiSecret !== process.env.API_SECRET) {
    return res.status(401).json({
      error: 'Unauthorized',
      message: 'Invalid API secret'
    });
  }

  const token = jwt.sign(
    {
      sub: 'service_account',
      type: 'service_token'
    },
    JWT_SECRET,
    { expiresIn: '365d' }
  );

  res.json({
    token,
    type: 'Bearer',
    expiresIn: '365d'
  });
});

module.exports = router;
