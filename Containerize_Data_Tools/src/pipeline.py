import os
import logging
from extract import extract_api_data
from transform import transform_data
from load import load_to_snowflake

def main():
    env = os.getenv("ENVIRONMENT", "development")
    log_level = os.getenv("LOG_LEVEL", "INFO")
    logging.basicConfig(level=log_level)

    # Extract
    raw_data = extract_api_data(
        api_url=os.getenv("API_URL"),
        api_key=os.getenv("API_KEY")
    )

    # Transform
    clean_data = transform_data(raw_data)

    # Load
    load_to_snowflake(
        data=clean_data,
        account=os.getenv("SNOWFLAKE_ACCOUNT"),
        user=os.getenv("SNOWFLAKE_USER"),
        password=os.getenv("SNOWFLAKE_PASSWORD"),
        database=os.getenv("SNOWFLAKE_DATABASE"),
        schema=os.getenv("SNOWFLAKE_SCHEMA")
    )

if __name__ == "__main__":
    main()
