# Smart Trolley Blueprint

## Overview

This document outlines the architecture and features of the Smart Trolley application, a multi-store e-commerce platform with a Flutter-based mobile application and a web-based admin panel.

## Features

### Customer Application

*   **Authentication:** Users can sign up and log in using their email and password.
*   **Store Selection:** Upon logging in, users can select a store to shop from.
*   **Product Browsing:** Users can browse products within the selected store.
*   **QR Code Scanning:** The application includes a QR code scanner for adding products to the cart.
*   **Shopping Cart:** Users can view and manage the items in their shopping cart.
*   **Real-time Trolley Updates:** The application communicates with the smart trolley to provide real-time updates on the cart's contents.

### Admin Panel

*   **Admin Authentication:** Administrators have a separate login screen to access the admin panel.
*   **Role-Based Access Control:** The system uses custom Firebase Authentication claims to ensure that only authorized administrators can access the admin panel.
*   **Store-Specific Dashboards:** Each administrator is associated with a specific store and can only manage that store's data.
*   **Product Management:** Administrators can add, edit, and delete products for their store.
*   **Trolley Monitoring:** The admin dashboard displays the real-time status of all trolleys in the store.
*   **Payment Verification:** A dedicated screen allows administrators to verify and process payments.
*   **Admin User Creation:** A Node.js script is provided to create new admin users and assign them to specific stores.

## Project Structure

The project is organized into the following directories:

*   `lib/`
    *   `admin/`: Contains the admin panel screens and logic.
    *   `auth/`: Handles user authentication.
    *   `core/`: Includes core application components like the theme provider.
    *   `data/`: Manages data models and services for products, trolleys, and stores.
    *   `features/`: Contains the customer-facing application features.
    *   `navigation/`: Defines the application's routing and navigation.
    *   `state/`: Manages the application's global state.
*   `admin_scripts/`: Contains the Node.js script for creating admin users.

