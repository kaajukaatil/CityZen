from flask_sqlalchemy import SQLAlchemy
from geoalchemy2 import Geometry

db = SQLAlchemy()

class Issue(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    title = db.Column(db.String(200), nullable=False)
    description = db.Column(db.Text, nullable=False)
    location = db.Column(Geometry(geometry_type='POINT', srid=4326), nullable=False)
    image_url = db.Column(db.String(500), nullable=False)
    status = db.Column(db.String(20), default='Pending', nullable=False)
    category = db.Column(db.String(50), nullable=False)
    created_at = db.Column(db.DateTime, server_default=db.func.now())

    def to_dict(self):
        # Helper function to convert the database object to a JSON-friendly dictionary
        point = db.session.scalar(self.location.ST_AsText())
        # Format is 'POINT(longitude latitude)'
        coords = point.replace('POINT(', '').replace(')', '').split(' ')
        
        return {
            'id': self.id,
            'title': self.title,
            'description': self.description,
            'latitude': float(coords[1]),
            'longitude': float(coords[0]),
            'image_url': self.image_url,
            'status': self.status,
            'category': self.category,
            'created_at': self.created_at.isoformat()
            }
