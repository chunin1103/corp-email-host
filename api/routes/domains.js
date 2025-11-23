const express = require('express');
const router = express.Router();
const Joi = require('joi');
const db = require('../utils/db');
const logger = require('../utils/logger');

const createDomainSchema = Joi.object({
  name: Joi.string().domain().required(),
  max_users: Joi.number().integer().min(-1).optional().default(-1),
  max_aliases: Joi.number().integer().min(-1).optional().default(-1),
  max_quota_bytes: Joi.number().integer().min(-1).optional().default(-1),
  comment: Joi.string().optional()
});

/**
 * GET /api/v1/domains
 * List all domains
 */
router.get('/', async (req, res, next) => {
  try {
    const result = await db.query(
      `SELECT name, max_users, max_aliases, max_quota_bytes, comment, created_at, updated_at
       FROM domain
       ORDER BY created_at DESC`
    );

    res.json({
      domains: result.rows.map(domain => ({
        name: domain.name,
        maxUsers: domain.max_users,
        maxAliases: domain.max_aliases,
        maxQuota: domain.max_quota_bytes,
        comment: domain.comment,
        createdAt: domain.created_at,
        updatedAt: domain.updated_at
      }))
    });

  } catch (err) {
    next(err);
  }
});

/**
 * GET /api/v1/domains/:name
 * Get domain details
 */
router.get('/:name', async (req, res, next) => {
  try {
    const { name } = req.params;

    const domainResult = await db.query(
      `SELECT name, max_users, max_aliases, max_quota_bytes, comment, created_at, updated_at
       FROM domain
       WHERE name = $1`,
      [name]
    );

    if (domainResult.rows.length === 0) {
      return res.status(404).json({
        error: 'Not Found',
        message: 'Domain not found'
      });
    }

    // Get user count
    const userCount = await db.query(
      'SELECT COUNT(*) as count FROM "user" WHERE email LIKE $1',
      [`%@${name}`]
    );

    // Get alias count
    const aliasCount = await db.query(
      'SELECT COUNT(*) as count FROM alias WHERE email LIKE $1',
      [`%@${name}`]
    );

    const domain = domainResult.rows[0];

    res.json({
      name: domain.name,
      maxUsers: domain.max_users,
      maxAliases: domain.max_aliases,
      maxQuota: domain.max_quota_bytes,
      comment: domain.comment,
      currentUsers: parseInt(userCount.rows[0].count),
      currentAliases: parseInt(aliasCount.rows[0].count),
      createdAt: domain.created_at,
      updatedAt: domain.updated_at
    });

  } catch (err) {
    next(err);
  }
});

/**
 * POST /api/v1/domains
 * Create new domain
 */
router.post('/', async (req, res, next) => {
  try {
    const { error, value } = createDomainSchema.validate(req.body);
    if (error) {
      return res.status(400).json({
        error: 'Validation Error',
        message: error.details[0].message
      });
    }

    const { name, max_users, max_aliases, max_quota_bytes, comment } = value;

    const result = await db.query(
      `INSERT INTO domain (name, max_users, max_aliases, max_quota_bytes, comment)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING name, max_users, max_aliases, max_quota_bytes, comment, created_at`,
      [name, max_users, max_aliases, max_quota_bytes, comment]
    );

    const newDomain = result.rows[0];

    logger.info('Domain created', { domain: name, createdBy: req.user?.email });

    res.status(201).json({
      message: 'Domain created successfully',
      domain: {
        name: newDomain.name,
        maxUsers: newDomain.max_users,
        maxAliases: newDomain.max_aliases,
        maxQuota: newDomain.max_quota_bytes,
        comment: newDomain.comment,
        createdAt: newDomain.created_at
      }
    });

  } catch (err) {
    if (err.code === '23505') {
      return res.status(409).json({
        error: 'Conflict',
        message: 'Domain already exists'
      });
    }
    next(err);
  }
});

/**
 * DELETE /api/v1/domains/:name
 * Delete domain
 */
router.delete('/:name', async (req, res, next) => {
  try {
    const { name } = req.params;

    // Check if domain has users
    const userCount = await db.query(
      'SELECT COUNT(*) as count FROM "user" WHERE email LIKE $1',
      [`%@${name}`]
    );

    if (parseInt(userCount.rows[0].count) > 0) {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'Cannot delete domain with existing users'
      });
    }

    const result = await db.query(
      'DELETE FROM domain WHERE name = $1 RETURNING name',
      [name]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({
        error: 'Not Found',
        message: 'Domain not found'
      });
    }

    logger.info('Domain deleted', { domain: name, deletedBy: req.user?.email });

    res.json({
      message: 'Domain deleted successfully',
      domain: result.rows[0].name
    });

  } catch (err) {
    next(err);
  }
});

module.exports = router;
