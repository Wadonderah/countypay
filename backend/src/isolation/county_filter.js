/**
 * County Filter Helper
 * 
 * Utility functions for adding county_id filters to database queries.
 * Ensures all queries are properly scoped to the user's county.
 */

const logger = require('../config/logger');

/**
 * Add county filter to WHERE clause
 * 
 * @param {number} countyId - County ID to filter by
 * @param {Array} params - Existing query parameters array
 * @returns {Object} Object with whereClause and updated params
 * 
 * @example
 * const { whereClause, params } = addCountyFilter(countyId, []);
 * const query = `SELECT * FROM transactions ${whereClause}`;
 * const result = await db.query(query, params);
 */
const addCountyFilter = (countyId, params = []) => {
  if (!countyId) {
    throw new Error('County ID is required for query filtering');
  }

  const paramIndex = params.length + 1;
  params.push(countyId);

  return {
    whereClause: `WHERE county_id = $${paramIndex}`,
    params,
  };
};

/**
 * Add county filter to existing WHERE clause
 * 
 * @param {number} countyId - County ID to filter by
 * @param {string} existingWhere - Existing WHERE clause
 * @param {Array} params - Existing query parameters array
 * @returns {Object} Object with whereClause and updated params
 * 
 * @example
 * const { whereClause, params } = addCountyFilterToExisting(
 *   countyId, 
 *   'WHERE status = $1', 
 *   ['completed']
 * );
 * // Result: 'WHERE status = $1 AND county_id = $2'
 */
const addCountyFilterToExisting = (countyId, existingWhere, params = []) => {
  if (!countyId) {
    throw new Error('County ID is required for query filtering');
  }

  const paramIndex = params.length + 1;
  params.push(countyId);

  const whereClause = existingWhere 
    ? `${existingWhere} AND county_id = $${paramIndex}`
    : `WHERE county_id = $${paramIndex}`;

  return {
    whereClause,
    params,
  };
};

/**
 * Build parameterized query with county filter
 * 
 * @param {string} baseQuery - Base SQL query without WHERE clause
 * @param {number} countyId - County ID to filter by
 * @param {Object} filters - Additional filters
 * @returns {Object} Object with query string and params array
 * 
 * @example
 * const { query, params } = buildCountyQuery(
 *   'SELECT * FROM transactions',
 *   countyId,
 *   { status: 'completed', ward_id: 5 }
 * );
 */
const buildCountyQuery = (baseQuery, countyId, filters = {}) => {
  if (!countyId) {
    throw new Error('County ID is required for query filtering');
  }

  const params = [countyId];
  let whereClause = 'WHERE county_id = $1';
  let paramIndex = 2;

  // Add additional filters
  Object.entries(filters).forEach(([key, value]) => {
    if (value !== undefined && value !== null) {
      whereClause += ` AND ${key} = $${paramIndex}`;
      params.push(value);
      paramIndex++;
    }
  });

  const query = `${baseQuery} ${whereClause}`;

  return { query, params };
};

/**
 * Validate that a resource belongs to the specified county
 * 
 * @param {Object} resource - Database resource object
 * @param {number} expectedCountyId - Expected county ID
 * @returns {boolean} True if resource belongs to county
 * @throws {Error} If resource doesn't belong to county
 * 
 * @example
 * const transaction = await getTransactionById(id);
 * validateResourceCounty(transaction, req.countyId);
 */
const validateResourceCounty = (resource, expectedCountyId) => {
  if (!resource) {
    throw new Error('Resource not found');
  }

  const resourceCountyId = resource.county_id || resource.countyId;

  if (!resourceCountyId) {
    throw new Error('Resource missing county_id');
  }

  if (parseInt(resourceCountyId) !== parseInt(expectedCountyId)) {
    logger.warn(`County mismatch: Resource belongs to County ${resourceCountyId}, expected County ${expectedCountyId}`);
    throw new Error('Access denied: Resource belongs to different county');
  }

  return true;
};

/**
 * Create a county-scoped query builder
 * 
 * @param {number} countyId - County ID to scope queries to
 * @returns {Object} Query builder object with helper methods
 * 
 * @example
 * const qb = createCountyQueryBuilder(req.countyId);
 * const { query, params } = qb.select('transactions')
 *   .where('status', 'completed')
 *   .where('amount >', 1000)
 *   .build();
 */
const createCountyQueryBuilder = (countyId) => {
  if (!countyId) {
    throw new Error('County ID is required for query builder');
  }

  const builder = {
    table: null,
    conditions: [`county_id = $1`],
    params: [countyId],
    paramIndex: 2,

    select(tableName) {
      this.table = tableName;
      return this;
    },

    where(condition, value) {
      if (value !== undefined && value !== null) {
        this.conditions.push(`${condition} $${this.paramIndex}`);
        this.params.push(value);
        this.paramIndex++;
      }
      return this;
    },

    whereIn(column, values) {
      if (values && values.length > 0) {
        const placeholders = values.map((_, i) => `$${this.paramIndex + i}`).join(', ');
        this.conditions.push(`${column} IN (${placeholders})`);
        this.params.push(...values);
        this.paramIndex += values.length;
      }
      return this;
    },

    build() {
      if (!this.table) {
        throw new Error('Table name is required');
      }

      const whereClause = this.conditions.length > 0 
        ? `WHERE ${this.conditions.join(' AND ')}`
        : '';

      return {
        query: `SELECT * FROM ${this.table} ${whereClause}`,
        params: this.params,
      };
    },
  };

  return builder;
};

/**
 * Ensure county_id is included in INSERT statements
 * 
 * @param {Object} data - Data object to insert
 * @param {number} countyId - County ID to add
 * @returns {Object} Data object with county_id
 * 
 * @example
 * const data = ensureCountyId({ name: 'Test', amount: 100 }, req.countyId);
 * // Result: { name: 'Test', amount: 100, county_id: 1 }
 */
const ensureCountyId = (data, countyId) => {
  if (!countyId) {
    throw new Error('County ID is required');
  }

  // Don't override if already set (but validate it matches)
  if (data.county_id || data.countyId) {
    const existingCountyId = data.county_id || data.countyId;
    if (parseInt(existingCountyId) !== parseInt(countyId)) {
      throw new Error('County ID mismatch in data');
    }
  }

  return {
    ...data,
    county_id: countyId,
  };
};

/**
 * Log county-filtered query for audit purposes
 * 
 * @param {string} query - SQL query
 * @param {Array} params - Query parameters
 * @param {Object} user - User object from request
 */
const logCountyQuery = (query, params, user) => {
  if (process.env.LOG_COUNTY_QUERIES === 'true') {
    logger.debug('County-filtered query:', {
      query,
      countyId: params[0],
      userId: user?.userId,
      email: user?.email,
      timestamp: new Date().toISOString(),
    });
  }
};

/**
 * Batch validate multiple resources belong to county
 * 
 * @param {Array} resources - Array of database resources
 * @param {number} expectedCountyId - Expected county ID
 * @returns {boolean} True if all resources belong to county
 * @throws {Error} If any resource doesn't belong to county
 */
const validateResourcesCounty = (resources, expectedCountyId) => {
  if (!Array.isArray(resources)) {
    throw new Error('Resources must be an array');
  }

  resources.forEach((resource, index) => {
    try {
      validateResourceCounty(resource, expectedCountyId);
    } catch (error) {
      throw new Error(`Resource at index ${index}: ${error.message}`, { cause: error });
    }
  });

  return true;
};

module.exports = {
  addCountyFilter,
  addCountyFilterToExisting,
  buildCountyQuery,
  validateResourceCounty,
  validateResourcesCounty,
  createCountyQueryBuilder,
  ensureCountyId,
  logCountyQuery,
};

// Made with Bob
