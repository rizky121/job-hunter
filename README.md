# Job Hunter

This is a Ruby on Rails application to help you find your job.

## Getting Started

These instructions will get you a copy of the project up and running on your local machine for development and testing purposes.

### Prerequisites

* Ruby 3.2.9
* Rails 7.1.3
* PostgreSQL

### Installation

1. Clone the repo
   ```sh
   git clone https://github.com/your_username/job_hunter.git
   ```
2. Install gems
   ```sh
   bundle install
   ```
4. Setup database config yml credentials
   file: 'config/database.yml'
4. Create the database
   ```sh
   rails db:create
   ```
4. Run the migrations
   ```sh
   pg_restore --verbose --clean --no-acl --no-owner -h localhost -U [postgres_username] -d job_hunter_dev backup-development.dump
   ```

## Usage

To run the app locally, use the following command:

```sh
rails server
```

Then open your browser and go to `http://localhost:3000`

## License

Distributed under the MIT License. See `LICENSE` for more information.