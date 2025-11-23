const logger = require('../utils/logger');

const errorHandler = (err, req, res, next) => {
  logger.error('Error occurred:', {
    error: err.message,
    stack: err.stack,
    path: req.path,
    method: req.method
  });

  // Joi validation error
  if (err.isJoi) {
    return res.status(400).json({
      error: 'Validation Error',
      message: err.details[0].message
    });
  }

  // Database error
  if (err.code && err.code.startsWith('23')) {
    return res.status(409).json({
      error: 'Database Constraint Error',
      message: 'The operation violates a database constraint'
    });
  }

  // Default error
  res.status(err.statusCode || 500).json({
    error: err.name || 'Internal Server Error',
    message: err.message || 'An unexpected error occurred'
  });
};

module.exports = { errorHandler };
