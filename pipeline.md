# Pipeline hoạt động và deploy ứng dụng

Tài liệu này mô tả luồng của ứng dụng đăng ký email từ mã nguồn đến lúc chạy trên Render bằng Docker. Dự án sử dụng Java Servlet/JSP, Maven để đóng gói thành WAR và Tomcat 9 để chạy WAR đó.

## 1. Sơ đồ tổng quát

```text
Người dùng mở trang web
    ↓
Tomcat phân phối / (welcome file)
    ↓
index.html + styles/main.css
    ↓ submit POST
/emailList → EmailListServlet.doPost()
    ↓ tạo User, gắn vào request
thanks.jsp → hiển thị thông tin

src/main/java + src/main/webapp + pom.xml
    ↓ Maven: mvn clean package
target/first_project_email-1.0-SNAPSHOT.war
    ↓ Dockerfile: COPY thành ROOT.war
Tomcat trong Docker container
    ↓ Render nhận lưu lượng tại cổng được cấu hình
URL công khai của dịch vụ
```

## 2. Cấu trúc tệp và vai trò

| Tệp/thư mục | Vai trò |
|---|---|
| [`pom.xml`](pom.xml) | Khai báo tọa độ Maven, kiểu đóng gói WAR và thư viện Servlet API. |
| [`src/main/java/murach/business/User.java`](src/main/java/murach/business/User.java) | Lớp dữ liệu lưu tên, họ và email của người dùng. |
| [`src/main/java/murach/email/EmailListServlet.java`](src/main/java/murach/email/EmailListServlet.java) | Nhận request tại servlet, đọc dữ liệu form, tạo `User` và chuyển tiếp tới trang phù hợp. |
| [`src/main/webapp/WEB-INF/web.xml`](src/main/webapp/WEB-INF/web.xml) | Khai báo servlet, ánh xạ URL `/emailList` và trang mặc định `index.html`. |
| [`src/main/webapp/index.html`](src/main/webapp/index.html) | Trang form đầu vào. |
| [`src/main/webapp/thanks.jsp`](src/main/webapp/thanks.jsp) | Trang phản hồi, đọc thuộc tính `user` từ request và hiển thị thông tin. |
| [`src/main/webapp/styles/main.css`](src/main/webapp/styles/main.css) | Định dạng form và các trang HTML/JSP. |
| [`src/main/webapp/index.jsp`](src/main/webapp/index.jsp) | JSP hiện có với nội dung “Hello World”; không được chọn làm trang mặc định vì `web.xml` chỉ định `index.html`. |
| [`Dockerfile`](Dockerfile) | Build WAR trong image Maven, sau đó chạy WAR bằng Tomcat trong image runtime. |

### Thứ tự phát triển và thứ tự chạy không giống nhau

Không có thứ tự bắt buộc phải tạo các tệp nguồn theo một trình tự nhất định. Khi phát triển, các tệp cần phối hợp với nhau: `User` biểu diễn dữ liệu, servlet xử lý dữ liệu, `web.xml` nối URL với servlet, HTML/JSP cung cấp giao diện. Khi chạy, request đi từ trình duyệt vào Tomcat rồi mới tới servlet.

Khi build, Maven xử lý các thành phần theo pha của lifecycle, không theo thứ tự tệp được tạo. Khi deploy, Docker build xong image runtime mới khởi động Tomcat.

## 3. Build từ mã nguồn bằng Maven

### 3.1. Maven lấy cấu hình từ `pom.xml`

Các giá trị chính:

- `groupId`: `com.murach`
- `artifactId`: `first_project_email`
- `version`: `1.0-SNAPSHOT`
- `packaging`: `war`

Vì `packaging` là `war`, kết quả đóng gói là một tệp WAR thay vì JAR.

Dependency `javax.servlet-api:4.0.1` có scope `provided`: mã nguồn cần API Servlet để biên dịch, nhưng ứng dụng không đóng gói API này như một thư viện runtime riêng. Tomcat cung cấp Servlet API khi chạy. Namespace `javax.servlet` trong mã nguồn cũng phù hợp với Tomcat 9 được khai báo trong Dockerfile.

### 3.2. Lệnh build trong Dockerfile

```dockerfile
RUN mvn clean package -DskipTests
```

Ý nghĩa theo thứ tự:

1. `mvn`: chạy Maven trong image builder `maven:3.9-eclipse-temurin-21`.
2. `clean`: xóa thư mục build cũ `target/` để tránh dùng lại kết quả biên dịch từ lần trước.
3. `package`: chạy các pha Maven cần thiết trước khi đóng gói, gồm biên dịch mã nguồn và tạo artifact WAR.
4. `-DskipTests`: bỏ qua việc thực thi test. Tùy cấu hình Maven, test source vẫn có thể được biên dịch; tùy chọn này không phải là kiểm thử ứng dụng.

Trong quá trình build, các kết quả thường thấy gồm:

```text
target/classes/                              các class Java đã biên dịch
target/<tên-artifact>/                       nội dung webapp đã bung
target/<artifactId>-<version>.war            gói WAR cuối cùng
```

Với cấu hình hiện tại, WAR có tên `first_project_email-1.0-SNAPSHOT.war`. Bên trong WAR, Maven kết hợp class đã biên dịch với tài nguyên web như HTML, JSP, CSS và `WEB-INF/web.xml`.

> `pom.xml` hiện chưa khai báo phiên bản Maven Compiler Plugin hoặc mức source/target Java. Docker builder dùng JDK 21, nhưng cấu hình compiler vẫn dựa vào mặc định/plugin mà Maven áp dụng. Nếu môi trường build khác nhau cho kết quả khác, nên khai báo phiên bản plugin và Java release một cách tường minh.

## 4. Luồng request của ứng dụng

### 4.1. Khởi động ứng dụng và mở trang đầu

Tomcat khởi động và triển khai `ROOT.war`. Trong WAR, `WEB-INF/web.xml` khai báo:

- Servlet class: `murach.email.EmailListServlet`.
- Tên servlet: `EmailListServlet`.
- URL pattern: `/emailList`.
- Welcome file: `index.html`.

Docker copy WAR thành tên `ROOT.war`; vì vậy context path của ứng dụng là `/`. Người dùng mở URL gốc của dịch vụ thì Tomcat tìm welcome file `index.html`, tức trang form nằm tại `src/main/webapp/index.html`.

Trang HTML liên kết stylesheet bằng `styles/main.css`, nên trình duyệt tải CSS cùng ứng dụng tại đường dẫn tương đối `/styles/main.css`.

### 4.2. Người dùng gửi form

Form trong `index.html` có:

```html
<form action="emailList" method="post">
    <input type="hidden" name="action" value="add">
```

- `action="emailList"` gửi request tới `/emailList` (đường dẫn tương đối so với context path `/`).
- `method="post"` gửi dữ liệu form trong HTTP POST.
- Trường ẩn `action=add` cho servlet biết đây là thao tác thêm/đăng ký.
- Ba trường `email`, `firstName`, `lastName` có `required`; trình duyệt kiểm tra chúng không rỗng trước khi gửi. `type="email"` còn kiểm tra định dạng email cơ bản ở phía trình duyệt.

Các kiểm tra HTML giúp trải nghiệm người dùng nhưng không thay thế kiểm tra dữ liệu ở server. Servlet hiện đọc trực tiếp các tham số và chưa tự kiểm tra giá trị null, rỗng hoặc email hợp lệ.

### 4.3. Servlet tiếp nhận và chọn trang

Trong `EmailListServlet`:

1. `doPost(...)` là điểm vào cho POST; Tomcat chọn nó nhờ ánh xạ `/emailList` trong `web.xml`.
2. `String url = "/index.html";` đặt trang mặc định nếu không có nhánh xử lý nào thay đổi URL.
3. `request.getParameter("action")` đọc giá trị trường `action`.
4. Nếu `action == null`, servlet gán `"join"`.
5. Nếu `action` là `"join"`, servlet giữ đường dẫn `/index.html`.
6. Nếu `action` là `"add"`, servlet đọc `firstName`, `lastName`, `email` từ request.
7. `new User(firstName, lastName, email)` gom ba giá trị thành một đối tượng dữ liệu.
8. `request.setAttribute("user", user)` đặt đối tượng vào request hiện tại. JSP có thể truy cập đối tượng này trong lúc xử lý cùng request.
9. Servlet đặt `url = "/thanks.jsp"` để chọn trang kết quả.
10. `getServletContext().getRequestDispatcher(url).forward(request, response)` chuyển tiếp request/response nội bộ tới trang đã chọn. Đây là forward phía server, không tạo một request mới từ trình duyệt.

Nếu `action` có giá trị khác cả `"join"` lẫn `"add"`, URL mặc định `/index.html` được dùng. `doGet(...)` gọi `doPost(...)`, vì vậy GET tới `/emailList` cũng đi qua cùng logic này, dù form chính gửi POST.

### 4.4. `User` lưu dữ liệu

`User.java` là JavaBean dữ liệu đơn giản:

- Ba field `firstName`, `lastName`, `email` giữ thông tin.
- Constructor không tham số khởi tạo các field thành chuỗi rỗng.
- Constructor ba tham số nhận dữ liệu từ servlet và gán vào các field.
- Getter `getFirstName()`, `getLastName()`, `getEmail()` cung cấp dữ liệu để Java/JSP đọc.
- Setter tương ứng cho phép cập nhật dữ liệu.
- `implements Serializable` cho phép đối tượng được tuần tự hóa nếu một thành phần Java cần khả năng đó; luồng hiện tại chỉ truyền đối tượng trong request và không chủ động ghi nó ra nơi lưu trữ.

### 4.5. JSP tạo trang cảm ơn

`thanks.jsp` nhận request đã được servlet forward tới:

- Directive `<%@ page ... %>` khai báo nội dung UTF-8 và ngôn ngữ Java.
- `${user.email}`, `${user.firstName}`, `${user.lastName}` là JSP Expression Language (EL). EL lấy thuộc tính `user` từ request rồi gọi getter tương ứng, ví dụ `${user.email}` tương đương việc đọc `getEmail()`.
- CSS được tải để giữ giao diện đồng nhất.
- Form `action="index.html" method="get"` cho phép quay lại trang nhập liệu.

Trang JSP kỳ vọng servlet đã đặt thuộc tính `user`. Truy cập JSP trực tiếp, không qua nhánh `"add"`, có thể khiến dữ liệu hiển thị rỗng.

## 5. Docker build và chạy ứng dụng

Dockerfile dùng multi-stage build để tách môi trường biên dịch khỏi môi trường chạy.

### Giai đoạn 1: builder

```dockerfile
FROM maven:3.9-eclipse-temurin-21 AS builder
WORKDIR /app
COPY . .
RUN mvn clean package -DskipTests
```

- `FROM ... AS builder`: dùng image có Maven và JDK 21; đặt tên stage là `builder`.
- `WORKDIR /app`: tạo/chọn thư mục làm việc trong container.
- `COPY . .`: copy build context (thường là repository) vào `/app`.
- `RUN ...`: biên dịch và đóng gói WAR trong image builder.

### Giai đoạn 2: runtime Tomcat

```dockerfile
FROM tomcat:9.0-jdk21-openjdk-slim
RUN rm -rf /usr/local/tomcat/webapps/ROOT
COPY --from=builder /app/target/*.war /usr/local/tomcat/webapps/ROOT.war
EXPOSE 8080
CMD ["catalina.sh", "run"]
```

- `FROM tomcat:...`: bắt đầu image runtime mới, có Tomcat 9 và JDK 21; các công cụ build của stage trước không cần có trong stage này.
- `RUN rm -rf .../ROOT`: xóa ứng dụng ROOT mặc định nếu image Tomcat có sẵn thư mục đó, tránh xung đột.
- `COPY --from=builder ...`: lấy WAR đã build từ stage `builder`, không lấy mã nguồn trực tiếp để chạy.
- Đích `ROOT.war` làm ứng dụng có context path `/`.
- `EXPOSE 8080` ghi nhận cổng mà Tomcat mặc định lắng nghe trong image. Lệnh này chỉ là metadata, không tự mở cổng trên Render.
- `CMD ["catalina.sh", "run"]` khởi động Tomcat ở foreground. Dạng JSON truyền lệnh trực tiếp, phù hợp để Docker theo dõi tiến trình chính và log.

## 6. Deploy lên Render bằng Dockerfile

### Chuẩn bị repository

1. Đẩy mã nguồn, `pom.xml` và `Dockerfile` lên repository Git được Render truy cập.
2. Đảm bảo Dockerfile nằm ở thư mục gốc của repository (đúng như cấu trúc hiện tại).
3. Thư mục `target/` là kết quả build, không phải đầu vào bắt buộc: Dockerfile tự chạy Maven để tạo WAR. Không cần commit WAR đã build trước.

### Tạo dịch vụ

1. Đăng nhập Render và chọn tạo **New Web Service**.
2. Kết nối repository chứa dự án.
3. Chọn loại môi trường **Docker** (không chọn runtime Java native, vì pipeline này dùng Dockerfile).
4. Chọn branch cần deploy.
5. Đặt **Root Directory** là thư mục chứa Dockerfile. Nếu Dockerfile ở gốc repository, để trống hoặc dùng giá trị mặc định.
6. Đặt **Dockerfile Path** là `./Dockerfile` nếu Render yêu cầu khai báo đường dẫn.
7. Chọn instance phù hợp rồi tạo Web Service.
8. Với deploy tự động, Render có thể build/deploy lại khi có commit mới trên branch đã chọn.

### Cấu hình cổng — cần khớp với Tomcat

Tomcat trong image này mặc định lắng nghe cổng `8080`. `EXPOSE 8080` không làm Tomcat tự đổi sang cổng do nền tảng cấp. Để Render chuyển tiếp request tới đúng cổng, cấu hình biến môi trường dịch vụ:

```text
PORT=8080
```

Giữ giá trị này đồng nhất với cổng Tomcat hiện lắng nghe. Nếu sau này đổi cấu hình connector của Tomcat, cập nhật `PORT` trên Render tương ứng. Chỉ đổi `EXPOSE` không đổi cổng thực tế mà Tomcat sử dụng.

### Theo dõi và kiểm tra

1. Mở log của lần deploy trên Render.
2. Trong log build, xác nhận `mvn clean package -DskipTests` hoàn tất và WAR được copy vào image runtime.
3. Trong log runtime, xác nhận Tomcat khởi động và triển khai ứng dụng ROOT thành công. Nếu không thấy ứng dụng chạy, kiểm tra lỗi Maven, lỗi deploy WAR và việc cấu hình cổng.
4. Mở URL Render cấp cho dịch vụ. Trang gốc phải hiển thị form.
5. Nhập email, tên, họ và nhấn **Join Now**. Trang cảm ơn phải hiển thị các giá trị đã gửi.

## 7. Những giới hạn cần biết

- `-DskipTests` khiến pipeline Docker không thực thi test; deploy thành công không đồng nghĩa test đã chạy.
- Ứng dụng hiện chỉ tạo `User` trong bộ nhớ của request. Không có database hay bước lưu danh sách email lâu dài.
- Kiểm tra `required` và `type="email"` được thực hiện ở trình duyệt; server chưa có validation tương ứng.
- Dockerfile copy toàn bộ build context bằng `COPY . .`. Có thể thêm `.dockerignore` để tránh gửi các tệp không cần thiết (chẳng hạn `.git/` và `target/`) vào Docker build context.
- `index.jsp` hiện không phải trang khởi đầu; welcome file đang là `index.html`.
