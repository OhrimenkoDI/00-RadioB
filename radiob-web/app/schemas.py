import datetime

from pydantic import BaseModel, ConfigDict


class LoginRequest(BaseModel):
    username: str
    password: str


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    username: str
    full_name: str
    is_admin: bool


class ComponentIn(BaseModel):
    type: str = ""
    nomin: str = ""
    value: float | None = None
    case_type: str = ""
    quantity: int = 0
    cell: str = ""
    description: str = ""


class ComponentOut(ComponentIn):
    model_config = ConfigDict(from_attributes=True)
    id: int
    created_at: datetime.datetime
    updated_at: datetime.datetime


class DocumentIn(BaseModel):
    title: str = ""
    comment: str = ""


class DocumentOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    component_id: int
    title: str
    comment: str
    original_filename: str
    content_type: str
    size_bytes: int
    created_at: datetime.datetime
