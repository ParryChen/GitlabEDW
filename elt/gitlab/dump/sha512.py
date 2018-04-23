#!/usr/bin/python

import sys, hashlib, argparse

if __name__ == "__main__":
  parser = argparse.ArgumentParser()
  parser.add_argument('-s', '--hash')
  args = parser.parse_args()
  if not args.hash:
    sys.exit(1)
  hash_object = hashlib.sha512(args.hash)
  hex_dig = hash_object.hexdigest()
  print(hex_dig)
