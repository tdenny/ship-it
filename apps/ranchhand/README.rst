==========
ranchhand
==========

Deploys the `ranchhand-dev/web <https://github.com/ranchhand-dev/web>`_ frontend
to the ranchhand AWS account's frontend bucket. There is no OpenTofu state: the
deploy is a workflow, ``.github/workflows/ranchhand-web.yml``.

To deploy a release, set ``web-version`` and the matching line of ``web.sha256``
(from the release's ``ranchhand-web.tar.gz.sha256``), then merge to ``main``.
The workflow downloads the release, rejects it if the checksum differs, writes
``js/config.js`` with the API address, uploads the files and deletes the ones
the release no longer has. A pull request only downloads and checks the release.
Rolling back is the same change to an earlier version.

The deploy assumes IAM Role ``gha-ranchhand-frontend-deploy``, which is defined
in ``deployer/ranchhand-web.tf`` and can only write to the bucket.

Set these in secrets/variables in the repository settings:

.. code-block:: bash

   RANCHHAND_WEB_DEPLOY_ROLE_ARN
   RANCHHAND_WEB_BUCKET
   RANCHHAND_API_BASE_URL
