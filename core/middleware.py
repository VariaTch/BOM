"""Явно задаёт charset=utf-8 для HTML/CSS/JS."""


class ForceUTF8CharsetMiddleware:
    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        response = self.get_response(request)
        ct = response.get('Content-Type', '')
        if ct.startswith('text/html') and 'charset' not in ct:
            response['Content-Type'] = 'text/html; charset=utf-8'
        elif ct.startswith('text/css') and 'charset' not in ct:
            response['Content-Type'] = 'text/css; charset=utf-8'
        elif ct.startswith('application/javascript') and 'charset' not in ct:
            response['Content-Type'] = 'application/javascript; charset=utf-8'
        return response
