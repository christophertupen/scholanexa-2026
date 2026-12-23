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

    # OAuth client ID Google untuk memverifikasi ID token login Google.
    # Beberapa ID dapat dipisahkan dengan koma (Android, iOS, web).
    google_client_ids: str = ""

    # Midtrans Snap. Kosongkan server key untuk menonaktifkan pembayaran online.
    midtrans_server_key: str = ""
    midtrans_client_key: str = ""
    midtrans_is_production: bool = False
    midtrans_finish_redirect_url: str = (
        "https://scholanexa.test/pembayaran/selesai"
    )

    # Origin Flutter web (dipisah koma). Default "*" untuk pengembangan lokal.
    cors_allow_origins: str = "*"

    @property
    def midtrans_enabled(self) -> bool:
        return bool(self.midtrans_server_key)

    @property
    def midtrans_snap_base_url(self) -> str:
        if self.midtrans_is_production:
            return "https://app.midtrans.com"

        return "https://app.sandbox.midtrans.com"

    @property
    def otp_signing_secret(self) -> str:
        """Rahasia HMAC untuk hash OTP; fallback ke JWT_SECRET."""
        return self.otp_secret or self.jwt_secret

    @property
    def google_client_id_list(self) -> list[str]:
        return [
            item.strip()
            for item in self.google_client_ids.split(",")
            if item.strip()
        ]


settings = Settings()
