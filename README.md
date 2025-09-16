# Odoo Billing & Invoicing App

A comprehensive Flutter mobile application for managing invoices and billing with Odoo ERP backend integration.

## Features

### 🔐 Authentication
- Login with Odoo credentials
- Server URL configuration
- Secure session management
- Auto-login functionality
- Multiple server configurations support

### 📊 Dashboard
- Invoice statistics overview
- Recent invoices display
- Quick action buttons
- Real-time data updates

### 📋 Invoice Management
- **View Invoices**: Browse all invoices with search and filter
- **Create Invoices**: Add new invoices with product/service lines
- **Edit Invoices**: Modify draft invoices
- **Invoice Approval**: Confirm draft invoices

### 💰 Payment Processing
- **Accept Payments**: Register payments on invoices
- Multiple payment methods (Cash, Bank, Card, Check, Online)
- Partial and full payment support
- Payment history tracking

### 🎨 Modern UI/UX
- Material Design 3
- Responsive design
- Smooth animations
- Intuitive navigation
- Beautiful gradient themes

## Screenshots

*Screenshots will be added once the app is running*

## Installation

### Prerequisites
- Flutter SDK (>=3.8.1)
- Dart SDK
- Android Studio / VS Code
- Odoo server (local or remote)

### Setup

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd billingapp
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   flutter run
   ```

## Configuration

### Odoo Server Setup
1. Ensure your Odoo server is running and accessible
2. Create a database with sample data
3. Note down the server URL and database name

### App Configuration
1. Launch the app
2. Enter your Odoo server details:
   - Server URL (e.g., http://localhost:8069)
   - Database name
   - Username and password

## Usage

### First Time Setup
1. Open the app
2. Configure your Odoo server connection
3. Login with your Odoo credentials
4. Start managing your invoices!

### Creating an Invoice
1. Go to Dashboard → Create Invoice
2. Select a customer
3. Add invoice lines with products/services
4. Set quantities and prices
5. Save the invoice

### Processing Payments
1. Open an invoice
2. Tap "Register Payment"
3. Choose payment method
4. Enter payment amount
5. Confirm payment

## Architecture

### Project Structure
```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
│   └── user_model.dart
├── providers/                # State management
│   ├── auth_provider.dart
│   └── invoice_provider.dart
├── screens/                  # UI screens
│   ├── login_screen.dart
│   ├── dashboard_screen.dart
│   ├── invoice_list_screen.dart
│   ├── invoice_detail_screen.dart
│   ├── create_invoice_screen.dart
│   └── payment_screen.dart
├── services/                 # API services
│   └── odoo_api_service.dart
└── widgets/                  # Reusable widgets
    ├── custom_button.dart
    ├── custom_text_field.dart
    └── dashboard_card.dart
```

### Key Technologies
- **Flutter**: Cross-platform mobile framework
- **Provider**: State management
- **Dio**: HTTP client for API calls
- **Hive**: Local storage
- **Material Design 3**: UI components

## API Integration

The app integrates with Odoo using JSON-RPC API:

### Authentication
- `common.authenticate`: User login
- `web.session_authenticate`: Session management

### Invoice Operations
- `account.move.search_read`: Fetch invoices
- `account.move.create`: Create new invoice
- `account.move.write`: Update invoice
- `account.move.action_post`: Confirm invoice

### Payment Operations
- `account.payment.register`: Register payments

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## Troubleshooting

### Common Issues

**Connection Error**
- Verify Odoo server is running
- Check server URL format
- Ensure network connectivity

**Authentication Failed**
- Verify username and password
- Check database name
- Ensure user has proper permissions

**Invoice Creation Failed**
- Verify customer exists
- Check product availability
- Ensure required fields are filled

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Create an issue on GitHub
- Contact: support@cybrosys.com

## Acknowledgments

- Flutter team for the amazing framework
- Odoo SA for the ERP system
- Material Design team for UI guidelines
