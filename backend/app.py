import os
from flask import Flask, request, jsonify, redirect, url_for
from flask_migrate import Migrate
from flask_cors import CORS
from dotenv import load_dotenv
from models import db, Issue
from flask_sqlalchemy import SQLAlchemy
from flask_bcrypt import Bcrypt
from flask_login import LoginManager, UserMixin, login_user, logout_user, login_required, current_user

# 1. App Initialization
app = Flask(__name__)

# 2. Configuration
# A secret key is needed for session management and other security features.
app.config['SECRET_KEY'] = 'your_super_secret_key' 
# Configure the SQLite database URI. 'site.db' will be the name of your database file.
app.config['SQLALCHEMY_DATABASE_URI'] = 'sqlite:///site.db' 

# 3. Initialize Extensions
db = SQLAlchemy(app)
bcrypt = Bcrypt(app)
login_manager = LoginManager(app)
# If a user tries to access a page they need to be logged in for, 
# Flask-Login will redirect them to the 'login' view.
login_manager.login_view = 'login'

load_dotenv()

app = Flask(_name_)
CORS(app)

# Database Configuration
app.config['SQLALCHEMY_DATABASE_URI'] = os.getenv('DATABASE_URL')
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False

# Initialize extensions
db.init_app(app)
migrate = Migrate(app, db)

db = SQLAlchemy(app)
bcrypt = Bcrypt(app)
login_manager = LoginManager(app)
login_manager.login_view = 'login' 

# --- API ROUTES ---

@app.route('/api/issues', methods=['GET'])
def get_issues():
    """This route sends all issues from the database to the mobile app."""
    issues = Issue.query.order_by(Issue.created_at.desc()).all()
    return jsonify([issue.to_dict() for issue in issues])

@app.route('/api/issues', methods=['POST'])
def create_issue():
    """This route receives a new issue report from the mobile app."""
    try:
        data = request.form
        image_url = "https://placehold.co/600x400/EEE/31343C?text=Issue+Image"
        
        latitude = data.get('latitude')
        longitude = data.get('longitude')
        title = data.get('title')
        description = data.get('description')
        # UPDATED: Get the new 'category' field from the request
        category = data.get('category')
        
        # UPDATED: Add category to the validation check
        if not all([latitude, longitude, title, description, category]):
            return jsonify({'error': 'Missing required fields'}), 400

        point = f'SRID=4236;POINT({longitude} {latitude})'

        new_issue = Issue(
            title=title,
            description=description,
            location=point,
            image_url=image_url,
            category=category, # UPDATED: Save the category to the database
        )
        
        db.session.add(new_issue)
        db.session.commit()

        print(f"SUCCESS: New issue '{title}' in category '{category}' created and saved.")
        return jsonify(new_issue.to_dict()), 201

    except Exception as e:
        print(f"ERROR: Could not create issue. {e}")
        db.session.rollback()
        return jsonify({'error': str(e)}), 500

if _name_ == 'main':
    app.run(debug=True)


@login_manager.user_loader
def load_user(user_id):
    return User.query.get(int(user_id))

# Define the User model for the database table
class User(db.Model, UserMixin):
    id = db.Column(db.Integer, primary_key=True)
    username = db.Column(db.String(20), unique=True, nullable=False)
    email = db.Column(db.String(120), unique=True, nullable=False)
    password = db.Column(db.String(60), nullable=False)

    def _repr_(self):
        return f"User('{self.username}', '{self.email}')"

# Create the database tables
with app.app_context():
    db.create_all()

# app.py (continued)

@app.route('/register', methods=['POST'])
def register():
    # Get JSON data from the request
    data = request.get_json()
    
    # Hash the password provided by the user
    hashed_password = bcrypt.generate_password_hash(data['password']).decode('utf-8')
    
    # Create a new User object
    new_user = User(username=data['username'], email=data['email'], password=hashed_password)
    
    # Add the new user to the database session and commit
    db.session.add(new_user)
    db.session.commit()
    
    return jsonify({'message': 'New user created successfully!'}), 201

# app.py (continued)

@app.route('/login', methods=['POST'])
def login():
    data = request.get_json()
    email = data.get('email')
    password = data.get('password')

    # Find the user by their email
    user = User.query.filter_by(email=email).first()

    # Check if the user exists and the password is correct
    if user and bcrypt.check_password_hash(user.password, password):
        # Log the user in
        login_user(user)
        return jsonify({'message': 'Logged in successfully!'}), 200
    
    return jsonify({'message': 'Login failed. Check email and password.'}), 401

# app.py (continued)

@app.route('/dashboard')
@login_required # This decorator protects the route
def dashboard():
    # current_user is a proxy from Flask-Login that represents the logged-in user
    return jsonify({'message': f'Welcome to your dashboard, {current_user.username}!'})

# app.py (continued)

@app.route('/logout')
@login_required
def logout():
    logout_user()
    return jsonify({'message': 'You have been logged out.'})

if __name__ == '_main_':
    app.run(debug=True)