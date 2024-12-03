{% snapshot gitlab_dotcom_subscription_user_add_on_assignments_snapshots %}

    {{
        config(
          unique_key='id',
          strategy='check',
          check_cols=['pgp_is_deleted'],
          invalidate_hard_deletes=True
        )
    }}

    SELECT *
    FROM {{ ref('gitlab_dotcom_subscription_user_add_on_assignments_source') }}
    WHERE pgp_is_deleted_updated_at IS NOT NULL

{% endsnapshot %}
