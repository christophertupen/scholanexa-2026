from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from .api import academic_router, auth_router, finance_router
from .auth_register import auth_register_router
from .config import settings
from .errors import ApiError

app = FastAPI(
    title=settings.app_name,
    docs_url="/api/docs",
    redoc_url="/api/redoc",
    openapi_url="/api/openapi.json",
)


@app.exception_handler(ApiError)
async def api_error_handler(_: Request, exc: ApiError) -> JSONResponse:
    content = {"message": exc.message}

    if exc.errors:
        content["errors"] = exc.errors

    return JSONResponse(status_code=exc.status_code, content=content)


@app.exception_handler(RequestValidationError)
async def validation_exception_handler(
    _: Request, exc: RequestValidationError
) -> JSONResponse:
    errors: dict[str, list[str]] = {}

    for error in exc.errors():
        location = list(error.get("loc", ()))

        if location and location[0] in ("body", "query", "path", "header"):
            location = location[1:]

        field = ".".join(str(part) for part in location) or "data"
        error_type = error.get("type", "")
        label = field.replace(".", " ").replace("_", " ")

        if error_type == "missing":
            message = f"The {label} field is required."
        elif error_type == "literal_error":
            message = f"The selected {label} is invalid."
        elif error_type == "value_error":
            message = f"The {label} field is invalid."
        else:
            message = error.get("msg", "The given data was invalid.")

        errors.setdefault(field, []).append(message)

    return JSONResponse(
        status_code=422,
        content={"message": "The given data was invalid.", "errors": errors},
    )


@app.get("/api/health")
async def health() -> dict:
    return {"status": "ok", "service": settings.app_name}


app.include_router(auth_router, prefix="/api")
app.include_router(auth_register_router, prefix="/api")
app.include_router(academic_router, prefix="/api")
app.include_router(finance_router, prefix="/api")
