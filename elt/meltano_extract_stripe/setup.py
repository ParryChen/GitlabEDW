# !/usr/bin/env python
from distutils.core import setup

setup(
    name='meltano-extract-stripe',
    version='1.0',
    description='Meltano Stripe extractor.',
    author='Alex Zamai',
    author_email='azamai@gitlab.com',
    url='https://gitlab.com/meltano/meltano',
    packages=['meltano.elt.stripe'],
    package_dir={'meltano.elt.meltano_extract_stripe': 'src'},
)
