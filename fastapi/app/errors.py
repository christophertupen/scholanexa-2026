class ApiError(Exception):
    def __init__(self, status_code: int, message: str, errors: dict | None = None):
        self.status_code = status_code
        self.message = message
        self.errors = errors
        super().__init__(message)


def unauthenticated() -> ApiError:
    return ApiError(401, "Unauthenticated.")


def forbidden() -> ApiError:
    return ApiError(403, "This action is unauthorized.")


def not_found(what: str = "Data") -> ApiError:
    return ApiError(404, f"{what} tidak ditemukan.")


def validation_error(field: str, message: str) -> ApiError:
    return ApiError(422, "The given data was invalid.", {field: [message]})
