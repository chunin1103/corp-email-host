const express = require('express');
const router = express.Router();
const bcrypt = require('bcrypt');
const Joi = require('joi');
const db = require('../utils/db');
const logger = require('../utils/logger');

// Validation schemas
const createUserSchema = Joi.object({
  email: Joi.string().email().required(),
  password: Joi.string().min(8).required(),
  display_name: Joi.string().optional(),
  quota: Joi.number().integer().min(0).optional().default(5 * 1024 * 1024 * 1024), // 5GB default
  enabled: Joi.boolean().optional().default(true),
  comment: Joi.string().optional()
});

const updateUserSchema = Joi.object({
  password: Joi.string().min(8).optional(),
  display_name: Joi.string().optional(),
  quota: Joi.number().integer().min(0).optional(),
  enabled: Joi.boolean().optional(),
  comment: Joi.string().optional()
}).min(1);

/**
 * GET /api/v1/users
 * List all users
 */
router.get('/', async (req, res, next) => {
  try {
    const { domain, enabled, limit = 100, offset = 0 } = req.query;

    let query = `
      SELECT email, displayed_name, quota_bytes, enabled, comment, created_at, updated_at
      FROM "user"
      WHERE 1=1
    `;
    const params = [];
    let paramCount = 1;

    if (domain) {
      query += ` AND email LIKE $${paramCount}`;
      params.push(`%@${domain}`);
      paramCount++;
    }

    if (enabled !== undefined) {
      query += ` AND enabled = $${paramCount}`;
      params.push(enabled === 'true');
      paramCount++;
    }

    query += ` ORDER BY created_at DESC LIMIT $${paramCount} OFFSET $${paramCount + 1}`;
    params.push(parseInt(limit), parseInt(offset));

    const result = await db.query(query, params);

    res.json({
      users: result.rows.map(user => ({
        email: user.email,
        displayName: user.displayed_name,
        quota: user.quota_bytes,
        enabled: user.enabled,
        comment: user.comment,
        createdAt: user.created_at,
        updatedAt: user.updated_at
      })),
      total: result.rows.length,
      limit: parseInt(limit),
      offset: parseInt(offset)
    });

  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/v1/users/:email
 * Get user details
 */
router.get('/:email', async (req, res, next) => {
  try {
    const { email } = req.params;

    const result = await db.query(
      `SELECT email, displayed_name, quota_bytes, quota_bytes_used, enabled, comment, created_at, updated_at
       FROM "user"
       WHERE email = $1`,
      [email]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        error: 'Not Found',
        message: 'User not found'
      });
    }

    const user = result.rows[0];

    res.json({
      email: user.email,
      displayName: user.displayed_name,
      quota: {
        total: user.quota_bytes,
        used: user.quota_bytes_used,
        available: user.quota_bytes - (user.quota_bytes_used || 0)
      },
      enabled: user.enabled,
      comment: user.comment,
      createdAt: user.created_at,
      updatedAt: user.updated_at
    });

  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/v1/users
 * Create new user
 */
router.post('/', async (req, res, next) => {
  try {
    // Validate request
    const { error, value } = createUserSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation Error',
        message: error.details[0].message
      });
    }

    const { email, password, display_name, quota, enabled, comment } = value;

    // Extract domain from email
    const domain = email.split('@')[1];

    // Check if domain exists
    const domainResult = await db.query(
      'SELECT name FROM domain WHERE name = $1',
      [domain]
    );

    if (domainResult.rows.length === 0) {
      return res.status(400).json({
        error: 'Invalid Domain',
        message: `Domain ${domain} is not configured in the system`
      });
    }

    // Hash password
    const passwordHash = await bcrypt.hash(password, 10);

    // Insert user
    const result = await db.query(
      `INSERT INTO "user" (email, password, displayed_name, quota_bytes, enabled, comment)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING email, displayed_name, quota_bytes, enabled, comment, created_at`,
      [email, passwordHash, display_name || email.split('@')[0], quota, enabled, comment]
    );

    const newUser = result.rows[0];

    logger.info('User created', { email, createdBy: req.user?.email });

    res.status(201).json({
      message: 'User created successfully',
      user: {
        email: newUser.email,
        displayName: newUser.displayed_name,
        quota: newUser.quota_bytes,
        enabled: newUser.enabled,
        comment: newUser.comment,
        createdAt: newUser.created_at
      }
    });

  } catch (err) {
    if (err.code === '23505') { // Unique violation
      return res.status(409).json({
        error: 'Conflict',
        message: 'User already exists'
      });
    }
    next(err);
  }
});

/**
 * PATCH /api/v1/users/:email
 * Update user
 */
router.patch('/:email', async (req, res, next) => {
  try {
    const { email } = req.params;

    // Validate request
    const { error, value } = updateUserSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation Error',
        message: error.details[0].message
      });
    }

    // Build update query dynamically
    const updates = [];
    const params = [email];
    let paramCount = 2;

    if (value.password) {
      const passwordHash = await bcrypt.hash(value.password, 10);
      updates.push(`password = $${paramCount}`);
      params.push(passwordHash);
      paramCount++;
    }

    if (value.display_name !== undefined) {
      updates.push(`displayed_name = $${paramCount}`);
      params.push(value.display_name);
      paramCount++;
    }

    if (value.quota !== undefined) {
      updates.push(`quota_bytes = $${paramCount}`);
      params.push(value.quota);
      paramCount++;
    }

    if (value.enabled !== undefined) {
      updates.push(`enabled = $${paramCount}`);
      params.push(value.enabled);
      paramCount++;
    }

    if (value.comment !== undefined) {
      updates.push(`comment = $${paramCount}`);
      params.push(value.comment);
      paramCount++;
    }

    if (updates.length === 0) {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'No valid fields to update'
      });
    }

    updates.push(`updated_at = NOW()`);

    const query = `
      UPDATE "user"
      SET ${updates.join(', ')}
      WHERE email = $1
      RETURNING email, displayed_name, quota_bytes, enabled, comment, updated_at
    `;

    const result = await db.query(query, params);

    if (result.rows.length === 0) {
      return res.status(404).json({
        error: 'Not Found',
        message: 'User not found'
      });
    }

    const updatedUser = result.rows[0];

    logger.info('User updated', { email, updatedBy: req.user?.email });

    res.json({
      message: 'User updated successfully',
      user: {
        email: updatedUser.email,
        displayName: updatedUser.displayed_name,
        quota: updatedUser.quota_bytes,
        enabled: updatedUser.enabled,
        comment: updatedUser.comment,
        updatedAt: updatedUser.updated_at
      }
    });

  } catch (err) {
    next(err);
  }
});

/**
 * DELETE /api/v1/users/:email
 * Delete user
 */
router.delete('/:email', async (req, res, next) => {
  try {
    const { email } = req.params;

    const result = await db.query(
      'DELETE FROM "user" WHERE email = $1 RETURNING email',
      [email]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        error: 'Not Found',
        message: 'User not found'
      });
    }

    logger.info('User deleted', { email, deletedBy: req.user?.email });

    res.json({
      message: 'User deleted successfully',
      email: result.rows[0].email
    });

  } catch (err) {
    next(err);
  }
});

module.exports = router;
