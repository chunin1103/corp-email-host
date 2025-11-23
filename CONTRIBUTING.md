# Contributing to Corporate Email Host

Thank you for your interest in contributing! This project provides a self-hosted email solution for tudiendongnghia.com.

## How to Contribute

### Reporting Issues

If you encounter a bug or have a feature request:

1. Check existing issues first
2. Create a new issue with:
   - Clear title
   - Detailed description
   - Steps to reproduce (for bugs)
   - Expected vs actual behavior
   - System information (OS, Docker version, etc.)

### Submitting Changes

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Make your changes
4. Test thoroughly
5. Commit with clear messages
6. Push to your fork
7. Create a pull request

### Development Setup

```bash
# Clone repository
git clone <your-fork-url>
cd corp-email-host

# Copy environment
cp .env.example .env

# Edit .env with test values
nano .env

# Deploy
./scripts/deploy.sh
```

### Testing Checklist

Before submitting a PR:

- [ ] Code follows existing style
- [ ] All services start successfully
- [ ] Email sending works
- [ ] Email receiving works
- [ ] API endpoints work
- [ ] Documentation updated
- [ ] No security vulnerabilities introduced

### Code Style

- **Shell scripts:** Use ShellCheck
- **JavaScript/Node.js:** Follow Airbnb style guide
- **YAML:** 2-space indentation
- **Markdown:** Use standard formatting

### Documentation

Update documentation when:
- Adding new features
- Changing configuration
- Modifying API endpoints
- Adding new scripts

## Project Structure

```
corp-email-host/
├── api/                    # Management API (Node.js)
├── docs/                   # Documentation
├── nginx/                  # Nginx configuration
├── scripts/                # Deployment & maintenance scripts
├── overrides/              # Service configuration overrides
├── docker-compose.yml      # Main orchestration
├── .env.example            # Environment template
└── README.md               # Main documentation
```

## Need Help?

- Read the documentation in `/docs`
- Check existing issues
- Run health check: `./scripts/health-check.sh`

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
