from glob import glob

files = glob('snowflake-dbt/macros/*.sql', recursive=True)

for filename in files:
    with open(filename, 'r') as stream:
        contents = stream.read()
        error_message = "Macro naming error in " + filename
        realfilename = filename.split('snowflake-dbt/macros/')[1].split('.sql')[0]
        isolating_macro = contents.split('macro ')[1].split('(')[0]
        if realfilename == isolating_macro in contents:
            pass
        elif realfilename == 'alter_warehouse':
        	pass
        else:
            raise ValueError(error_message)
