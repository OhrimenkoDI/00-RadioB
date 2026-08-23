import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict, Field, field_validator


class LoginRequest(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)
    username: str = Field(min_length=1, max_length=50)
    password: str = Field(min_length=1, max_length=1024)


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: int
    username: str
    full_name: str
    is_admin: bool


def _validate_password(password: str) -> str:
    if len(password) < 10:
        raise ValueError("Пароль должен содержать не менее 10 символов")
    if len(password.encode("utf-8")) > 72:
        raise ValueError("Пароль не должен превышать 72 байта UTF-8")
    return password


class UserCreate(BaseModel):
    username: str = Field(min_length=1, max_length=50)
    full_name: str = Field(default="", max_length=150)
    is_admin: bool = False
    password: str

    @field_validator("username", "full_name")
    @classmethod
    def strip_text(cls, value: str) -> str:
        return value.strip()

    @field_validator("username")
    @classmethod
    def username_not_blank(cls, value: str) -> str:
        if not value:
            raise ValueError("Логин не должен быть пустым")
        return value

    @field_validator("password")
    @classmethod
    def password_is_valid(cls, value: str) -> str:
        return _validate_password(value)


class UserUpdate(BaseModel):
    username: str = Field(min_length=1, max_length=50)
    full_name: str = Field(default="", max_length=150)
    is_admin: bool = False
    password: str | None = None

    @field_validator("username", "full_name")
    @classmethod
    def strip_text(cls, value: str) -> str:
        return value.strip()

    @field_validator("username")
    @classmethod
    def username_not_blank(cls, value: str) -> str:
        if not value:
            raise ValueError("Логин не должен быть пустым")
        return value

    @field_validator("password")
    @classmethod
    def password_is_valid(cls, value: str | None) -> str | None:
        return None if value is None else _validate_password(value)


class ComponentIn(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)
    type: str = Field(default="", max_length=50)
    nomin: str = Field(min_length=1, max_length=100)
    value: Decimal | None = Field(default=None, max_digits=14, decimal_places=4)
    case_type: str = Field(default="", max_length=50)
    quantity: int = Field(default=0, ge=0)
    cell: str = Field(default="", max_length=20)
    description: str = Field(default="", max_length=20_000)


class ComponentUpdate(ComponentIn):
    version_id: int = Field(ge=1)


class ComponentOut(ComponentIn):
    model_config = ConfigDict(from_attributes=True)
    id: int
    version_id: int
    created_at: datetime.datetime
    updated_at: datetime.datetime


class DocumentIn(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)
    title: str = Field(default="", max_length=150)
    comment: str = Field(default="", max_length=20_000)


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
