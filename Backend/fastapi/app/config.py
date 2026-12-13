from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    app_name: str = "ScholaNexa API"
    database_url: str = (
        "postgresql+asyncpg://scholanexa:p455w0rd@db:5432/scholanexa"
    )
    jwt_secret: str = "change-me-in-production"
    jwt_algorithm: str = "HS256"
    jwt_expire_minutes: int = 120

    smtp_host: str = "mailpit"
    smtp_port: int = 1025
    smtp_user: str = ""
    smtp_password: str = ""
    smtp_starttls: bool = False
    mail_from_address: str = "no-reply@scholanexa.test"
    mail_from_name: str = "ScholaNexa"

    otp_secret: str | None = None
    upload_dir: str = "storage/uploads"

    # Origin Flutter web (dipisah koma). Default "*" untuk pengembangan lokal.
    cors_allow_origins: str = "*"

    @property
    def otp_signing_secret(self) -> str:
        """Rahasia HMAC untuk hash OTP; fallback ke JWT_SECRET."""
        return self.otp_secret or self.jwt_secret


settings = Settings()
