<%@ taglib prefix="c"
    uri="http://java.sun.com/jsp/jstl/core" %>
<%@ page import="java.util.Calendar" %>

<%
    Calendar calendar = Calendar.getInstance();
    int year = calendar.get(Calendar.YEAR);
%>

<footer>
    <p>Copyright &copy; ${currentYear}</p>
</footer>