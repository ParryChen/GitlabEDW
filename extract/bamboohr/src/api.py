import os
from logging import exception, info, basicConfig

import requests



class BambooAPI():


    def __init__(self, subdomain='', api_token=None, datatype='JSON', timeout=120):
        self.subdomain = subdomain

        self.base_url = f"https://api.bamboohr.com/api/gateway.php/{subdomain}/v1/"

        if api_token is not None:
            self.api_token = api_token
        else:
            self.api_token = os.environ.get('BAMBOOHR_API_TOKEN')
        if self.api_token is None:
            raise Exception('BambooHR API token not configured')

        # JSON or XML
        self.datatype = datatype

        # Global headers
        self.headers = {}

        self.timeout = timeout

        if self.datatype == 'JSON':
            self.headers.update({'Accept': 'application/json'})


    def get_employee_directory(self):
        """
        API method for returning a globally shared company directory.
        http://www.bamboohr.com/api/documentation/employees.php#getEmployeeDirectory
        @return: A list of employee dictionaries which is a list of employees in the directory.
        """
        url = self.base_url + 'employees/directory'
        r = requests.get(url, timeout=self.timeout, headers=self.headers, auth=(self.api_token, '.'))
        r.raise_for_status()

        data = r.json()
        employees = data['employees']

        return employees


    def get_tabular_data(self, table_name, employee_id='all'):
        """
        API method to retrieve tabular data for an employee, or all employees if employee_id argument is 'all' (the default).
        See http://www.bamboohr.com/api/documentation/tables.php for a list of available tables.
        @return A dictionary with employee ID as key and a list of dictionaries, each dictionary showing
        the values of the table's fields for a particular date, which is stored by key 'date' in the dictionary.
        """
        url = self.base_url + 'employees/{}/tables/{}'.format(employee_id, table_name)
        r = requests.get(url, timeout=self.timeout, headers=self.headers, auth=(self.api_token, '.'))
        r.raise_for_status()

        data = r.json()
        return data

